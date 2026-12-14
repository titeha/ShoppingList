#!/usr/bin/env bash
#
# gate-selftest.sh — самопроверка tools/gate.sh.
#
# Прогоняет гейт на 4 случаях саботажа (карточка M0-S1, §5 / EXECUTOR.md):
#   1. падающий тест           → гейт должен вернуть 1;
#   2. ноль тестов             → гейт должен вернуть 1 «тесты не запустились»;
#   3. предупреждение Kotlin   → гейт должен вернуть 1;
#   4. деградация гейта        → вызов тестов подменён на `true`, гейт всё равно красный.
# На чистом коде гейт даёт 0, поэтому здесь намеренно портим копию репозитория.
#
# Если гейт на любом саботажe отдал «зелёно» (код 0) — самопроверка ПАДАЕТ с указанием
# сценария: иначе «зелёный» гейт может быть просто неработающим (тихо сломался → все шаги
# дальше зелёные на мёртвой проверке).
#
# Правила (tasks/M0-S1, EXECUTOR.md):
#   - работаем в копии (mktemp); рабочее дерево не трогаем;
#   - клон кладём в НЕкириллический путь (AGP ругается на кириллицу в пути);
#   - в конце — чистка: все копии + демон Gradle, следов не остаётся.
#
# Использование: ./tools/gate-selftest.sh
# Выход: 0 — все 4 саботажа гейт отработал как красные (1); 1 — гейт где-то дал «зелёно».

set -euo pipefail

# --- самонавигация: корень репозитория и гейт --------------------------------
ROOT="$(git rev-parse --show-toplevel)"
cd "$ROOT"
GATE="$ROOT/tools/gate.sh"
if [[ ! -x "$GATE" ]]; then
  echo "FATAL: гейт не найден или не исполняем: $GATE" >&2
  exit 1
fi

# Клады — все копии; чистим вместе в конце.
CLONES=()
cleanup() {
  local c
  for c in "${CLONES[@]:-}"; do
    [[ -n "$c" ]] && rm -rf "$c" >/dev/null 2>&1 || true
  done
  pkill -f 'GradleDaemon' >/dev/null 2>&1 || true
}
trap cleanup EXIT

# Клон кладём в НЕкириллический путь — сосед репозитория на том же диске. Гейт ещё
# не закоммичен, поэтому клаём в копию рабочую версию гейта — копия получается
# самодостаточной, и саботаж (в т.ч. правка самого гейта) бьёт по копии, не по дереву.
clone_repo() {
  local parent dst
  parent="$(dirname "$ROOT")"
  dst="$(mktemp -d "$parent/SLWS-XXXXXX")"
  git clone --quiet "file://$ROOT" "$dst" >/dev/null 2>&1
  mkdir -p "$dst/tools"
  cp "$GATE" "$dst/tools/gate.sh"
  CLONES+=("$dst")
  printf '%s' "$dst"
}

# --- гостевой гейт в копии ---------------------------------------------------
run_gate() { # $1 = рабочая копия
  local copy="$1"
  (
    cd "$copy/android-app"
    # Гейт из копии (рабочая версия, см. clone_repo); GRADLE_USER_HOME — общий
    # (зависимости в кэше, это не сценарий «чистая машина», он проверяется отдельно).
    bash "$copy/tools/gate.sh"
  )
}

# Печатает заголовок случая, применяет саботаж (аргумент — функция), требует код 1.
# Возвращает 1, только если гейт по ошибке дал «зелёно» — вызываем с `|| bad=1`,
# чтобы это не роняло скрипт через set -e раньше финального отчёта.
expect_red() { # $1 = имя, $2 = функция саботажа
  local name="$1" sabotage="$2" copy out rc note
  copy="$(clone_repo)"
  echo "────────────────────────────────────────────────────────"
  echo "СЛУЧАЙ [$name]"
  echo "копия: $copy"
  "$sabotage" "$copy"
  set +e
  out="$(run_gate "$copy" 2>&1)"; rc=$?
  set -e
  if [[ $rc -eq 0 ]]; then
    echo ">>> ОШИБКА: гейт вернул 0 (зелёный), а должен быть 1. Сценарий: $name."
    echo "────────────────────────────────────────────────────────"
    printf '%s\n' "$out"
    return 1
  fi
  # покажем, почему гейт красный (последние значимые строки)
  note="$(printf '%s\n' "$out" \
    | grep -iE 'FAIL|error|красн|sabotage|not found|missing|build failed|не запустил|0 тест' \
    | tail -n 3 || true)"
  echo ">>> гейт вернул $rc (красный) — верно."
  [[ -n "$note" ]] && { echo "--- почему красный: ---"; printf '%s\n' "$note"; }
}

# --- 4 саботажа (по карточке) ------------------------------------------------
# 1) Падающий тест.
sab_test_failure() {
  local copy="$1"
  mkdir -p "$copy/android-app/app/src/test/java/ru/titeha/shoppinglist"
  cat > "$copy/android-app/app/src/test/java/ru/titeha/shoppinglist/SabotageFailTest.kt" <<'EOF'
package ru.titeha.shoppinglist

import org.junit.Assert.assertEquals
import org.junit.Test

class SabotageFailTest {
    @Test fun deliberatelyFails() {
        assertEquals("должно быть равно", 1, 2)
    }
}
EOF
}

# 2) Ноль тестов: убираем @Test-методы — сборка проходит, но тестов 0.
sab_zero_tests() {
  local copy="$1"
  local f
  for f in \
    "$copy/android-app/app/src/test/java/ru/titeha/shoppinglist/BuildInfoTest.kt" \
    "$copy/android-app/app/src/test/java/ru/titeha/shoppinglist/BuildConfigContractTest.kt"; do
    [[ -f "$f" ]] || continue
    sed -i -E '/@Test[[:space:]]*$/d' "$f"
  done
}

# 3) Предупреждение компилятора Kotlin: устаревший вызов в основном коде.
sab_kotlin_warning() {
  local copy="$1"
  cat > "$copy/android-app/app/src/main/java/ru/titeha/shoppinglist/SabotageWarn.kt" <<'EOF'
package ru.titeha.shoppinglist

object SabotageWarn {
    // capitalize() устарел — компилятор Kotlin выдаст предупреждение.
    fun f(): String = "abc".capitalize()
}
EOF
}

# 4) Деградация самого гейта: вызов тестов подменён на `true`. Гейт «прогоняет»
#    пустышку (успех, но XML не появляется). Если гейт проверяет только код
#    возврата задачи — он вернёт 0 (баг); проверяющий отчёты — 1 (верно).
sab_gate_degraded() {
  local copy="$1"
  sed -i 's#gradle :app:testDebugUnitTest --console=plain#true#' \
    "$copy/tools/gate.sh"
}

# --- прогон ------------------------------------------------------------------
echo "gate-selftest: прогон гейта $GATE на 4 случаях саботажа"
echo "гейт: $GATE"
echo "корень: $ROOT"

bad=0
expect_red "тесты (падающий тест)"        sab_test_failure || bad=1
expect_red "тесты (ноль тестов)"          sab_zero_tests       || bad=1
expect_red "компилятор Kotlin (warning)"  sab_kotlin_warning   || bad=1
expect_red "деградация гейта (test→true)" sab_gate_degraded    || bad=1

echo "────────────────────────────────────────────────────────"
if [[ $bad -eq 0 ]]; then
  echo "OK: все 4 саботажа гейт отработал как красные (код 1)."
  exit 0
else
  echo "FAIL: гейт где-то дал «зелёно» на саботажe."
  exit 1
fi
