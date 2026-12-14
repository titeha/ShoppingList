#!/usr/bin/env bash
#
# gate.sh — гейт проверки «сборка / тесты / линт / локализация» для Android-модуля.
#
# Этапы (карточка M0-S1, EXECUTOR.md):
#   1. :app:assembleDebug      — сборка debug; ловим предупреждения КОМПИЛЯТОРА Kotlin.
#   2. :app:testDebugUnitTest  — юнит-тесты; разбираем XML-отчёты (0 тестов = провал).
#   3. :app:lintDebug          — Android Lint с abortOnError=true (ошибки = провал).
#   4. локализация             — запрет на кириллицу в СТРОКОВЫХ ЛИТЕРАЛАХ КОДА
#                               (UI-текст в обход strings.xml); в strings.xml — ок.
#
# Правило предупреждений (находка критика 2026-12-14): ловим `warning:` КОМПИЛЯТОРА
# Kotlin (по строке), НЕ ловим `WARNING:` Gradle/JVM и «Deprecated Gradle features».
#
# В конце — сводка: запущено тестов / сбоев / ошибок / предупреждений компилятора /
# предупреждений линта сверх baseline / вердикт. Выход 0 = зелёный, 1 = красный.
#
# Использование: ./tools/gate.sh
# Настройки окружения (ANDROID_HOME, JAVA_HOME, SDK) — из docs/TOOLCHAIN.md.
# Гейт НЕ должен меняться под требования сборки: если он красный — чиним код, не гейт.

set -euo pipefail

# --- самонавигация: корень репозитория ----------------------------------------
ROOT="$(git rev-parse --show-toplevel)"
cd "$ROOT"
APPROOT="$ROOT/android-app"
APP="$APPROOT/app"
GW="$APPROOT/gradlew"
WORKDIR="$(mktemp -d)"

# Gradle-проект живёт в android-app/, а не в корне репозитория — поэтому каждый вызов
# gradlew проходит --project-dir. Иначе Gradle сообщает «does not contain a Gradle build».
gradle() { "$GW" --project-dir "$APPROOT" "$@"; }

cleanup() { rm -rf "$WORKDIR" >/dev/null 2>&1 || true; }
trap cleanup EXIT

# --- цвета и флаги ------------------------------------------------------------
RED=$(printf '\033[31m'); GREEN=$(printf '\033[32m'); YELLOW=$(printf '\033[33m'); RESET=$(printf '\033[0m')
RED_RESULT=0
KOTLIN_WARN=0; LINT_WARNINGS=0

fail() { if [[ "$RED_RESULT" -eq 0 ]]; then RED_RESULT=1; fi; echo "${RED}FAIL: $*${RESET}" >&2; }

# --- 1. сборка ---------------------------------------------------------------
echo "${YELLOW}[1/4] assembleDebug${RESET}"
if gradle :app:assembleDebug --console=plain >"$WORKDIR/build.log" 2>&1; then
  # Предупреждения КОМПИЛЯТОРА Kotlin: строки вида "w: ...warning:...".
  KOTLIN_WARN="$(grep -cE '^w: ' "$WORKDIR/build.log" || true)"
  KOTLIN_WARN="${KOTLIN_WARN:-0}"
  if [[ "$KOTLIN_WARN" -gt 0 ]]; then
    fail "assembleDebug: предупреждений Kotlin: $KOTLIN_WARN (см. лог)"
    grep -E '^w: ' "$WORKDIR/build.log" | head -n 10 >&2 || true
  fi
  echo "${GREEN}  сборка OK${RESET} (предупреждений Kotlin: $KOTLIN_WARN)"
else
  fail "assembleDebug: сборка не прошла (см. лог)"
  echo "----- последние строки лога -----"
  tail -n 25 "$WORKDIR/build.log" >&2
fi

# --- 2. тесты ----------------------------------------------------------------
echo "${YELLOW}[2/4] testDebugUnitTest${RESET}"
# Прогоняем тесты и ВСЕГДА разбираем XML-отчёты (даже если задача упала, например
# при «0 тестов» — тогда Gradle роняет сборку, но суть в том, что тестов нет).
gradle_rc=0
gradle :app:testDebugUnitTest --console=plain >"$WORKDIR/test.log" 2>&1 || gradle_rc=$?
if [[ "$RED_RESULT" -eq 0 ]]; then
  XML_DIR="$APP/build/test-results/testDebugUnitTest"
  shopt -s nullglob
  xmls=("$XML_DIR"/TEST-*.xml)
  shopt -u nullglob
  if [[ ${#xmls[@]} -eq 0 ]]; then
    fail "тесты: нет XML-отчётов в $XML_DIR (нужен хотя бы один)"
  else
    tests=0; tfails=0; terrors=0
    for f in "${xmls[@]}"; do
      line="$(grep -oE '<testsuite[^>]*>' "$f" | head -n1)"
      get_num() { printf '%s' "$line" | grep -oE "$1=\"[0-9]+\"" | tail -n1 | sed -E "s/.*=\"([0-9]+)\"/\1/" || true; }
      t="$(get_num 'tests')"; tf="$(get_num 'failures')"; te="$(get_num 'errors')"
      tests=$((tests + ${t:-0}))
      tfails=$((tfails + ${tf:-0}))
      terrors=$((terrors + ${te:-0}))
    done
    TESTS=$tests; TEST_FAILURES=$tfails; TEST_ERRORS=$terrors
    # Приоритет — «тесты не запустились» (0 тестов), затем сбоев/описок, затем код задачи.
    if [[ "$tests" -eq 0 ]]; then
      fail "тесты: тесты не запустились (0 тестов, нужно > 0)"
    elif [[ "$tfails" -gt 0 || "$terrors" -gt 0 ]]; then
      fail "тесты: $tfails сбоев / $terrors ошибок (нужно 0)"
    elif [[ "$gradle_rc" -ne 0 ]]; then
      fail "тесты: задача testDebugUnitTest упала (код $gradle_rc, см. лог)"
    else
      echo "${GREEN}  тесты OK${RESET} ($tests пройдено, сбоев 0, ошибок 0)"
    fi
  fi
fi

# --- 3. линт -----------------------------------------------------------------
echo "${YELLOW}[3/4] lintDebug${RESET}"
if [[ "$RED_RESULT" -eq 0 ]] && ! gradle :app:lintDebug --console=plain >"$WORKDIR/lint.log" 2>&1; then
  fail "lintDebug: линт нашёл ошибки (abortOnError=true, см. лог)."
  echo "----- последние строки лога -----"
  tail -n 25 "$WORKDIR/lint.log" >&2
else
  if [[ "$RED_RESULT" -eq 0 ]]; then
    LINT_XML="$(find "$APP/build/reports" -name 'lint-results-debug.xml' 2>/dev/null | head -n1)"
    if [[ -n "$LINT_XML" ]]; then
      LINT_ERRORS="$(grep -oE 'severity="Error"' "$LINT_XML" 2>/dev/null | wc -l | tr -d ' ')" || true
      LINT_WARNINGS="$(grep -oE 'severity="Warning"' "$LINT_XML" 2>/dev/null | wc -l | tr -d ' ')" || true
      # Бейслайн (build.gradle.kts: lint.baseline) подают осознанно принятые
      # предупреждения — в отчёте остаются только «сверх baseline».
      if [[ "${LINT_ERRORS:-0}" -gt 0 ]]; then
        fail "lintDebug: ошибок линта: $LINT_ERRORS (нужно 0)"
      elif [[ "${LINT_WARNINGS:-0}" -gt 0 ]]; then
        fail "lintDebug: предупреждений сверх baseline: $LINT_WARNINGS (см. лог)"
      else
        echo "${GREEN}  линт OK${RESET} (ошибок 0, предупреждений сверх baseline: 0)"
      fi
    fi
  fi
fi

# --- 4. локализация ----------------------------------------------------------
echo "${YELLOW}[4/4] локализация (кириллица в строках кода)"
if [[ "$RED_RESULT" -eq 0 ]]; then
  # Кириллица в СТРОКОВЫХ ЛИТЕРАЛАХ КОДА (.kt/.java) = UI-текст в обход strings.xml.
  # В strings.xml, в комментариях и в данных — ок. Ищем строки-литералы с кириллицей.
  LOC_HITS="$(LC_ALL=C.UTF-8 grep -rnP '"[^"]*[\\x{0400}-\\x{04FF}][^"]*"' "$APP/src/main" "$APP/src/test" 2>/dev/null || true)"
  if [[ -n "$LOC_HITS" ]]; then
    fail "локализация: кириллица в строках КОДА (см. ниже)."
    printf '%s\n' "$LOC_HITS" | head -n 10 >&2
  else
    echo "${GREEN}  локализация OK${RESET} (кириллицы в строках кода нет)"
  fi
fi

# --- сводка и вердикт --------------------------------------------------------
echo "────────────────────────────────────────────────────────"
echo "СВОДКА:"
echo "  тестов запущено:        ${TESTS:-0}"
echo "  сбоев тестов:           ${TEST_FAILURES:-0}"
echo "  ошибок тестов:          ${TEST_ERRORS:-0}"
echo "  предупреждений Kotlin:  ${KOTLIN_WARN}"
echo "  предупреждений линта:   ${LINT_WARNINGS:-0} (сверх baseline)"
if [[ "$RED_RESULT" -eq 0 ]]; then
  echo "${GREEN}РЕЗУЛЬТАТ: ЗЕЛЁНЫЙ (gate passes)${RESET}"
  exit 0
else
  echo "${RED}РЕЗУЛЬТАТ: КРАСНЫЙ (gate fails)${RESET}"
  exit 1
fi
