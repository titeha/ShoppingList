# M0-S1 — Каркас, гейт проверки, доступ к устройству

**Статус:** pending · **Зависимости:** P1, P2 (S1-a, S1-b), P3 (S1-c), P5 (разбор аудита) ·
**Исполнитель:** класс S · **Ревьюер:** класс ≥ M, другое семейство (столбец фиксируется в `tasks/INDEX.md`,
перечень семейств — `docs/EXECUTION.md` §1.1) · **Критик:** третье семейство · **Оценка:** 4–6 ч

## Зачем

Пока нет воспроизводимой сборки, проверяемого гейта и способа посмотреть приложение на телефоне, любое
«сделано» unverifiable: исполнитель будет проверять себя на глаз, а ревьюер — верить. Этот шаг создаёт три
инструмента, на которых держится приёмка всех последующих шагов, и потому требует особенной строгости:
**проверка проверки важнее самого каркаса**.

## Границы

**Можно создавать/менять (белый список, всё остальное — нельзя):** `android-app/**`, `tools/**`,
`docs/TOOLCHAIN.md`, `docs/DEPENDENCIES.md`, `docs/ADR/**` (только **новые** файлы),
`.pi/skills/shoppinglist-phone/**`, `tasks/INDEX.md` (только строки этого шага), `.agent/device/**`.

**Нельзя (явно, конфликтов с «можно» нет):** `docs/ARCHITECTURE.md`, `docs/DATA_MODEL.md`, `docs/SECURITY.md`,
`docs/ROADMAP.md`, `docs/EXECUTION.md`, `docs/DEV_RULES.md`, `AGENTS.md`, `README.md`, `shared/**`,
`.gitignore`, `tasks/TEMPLATE.md`, чужие карточки `tasks/*.md`.

Замечание по `shared/**`: он закрыт до **S5-b** (golden-векторы ₽/кг) — там он открывается явной строкой
в карточке S5-b, а не «потому что в M0.2 уже можно».
**Дополнительно запрещено:** зависимости без записи в `docs/DEPENDENCIES.md`; Room, сеть, сериализация,
DI-фреймворки, навигация — они появляются в своих карточках; `fallbackToDestructiveMigration`; любой
бизнес-код «на будущее»; `git push`.

## Входные данные окружения (проверено архитектором 2026-12-09, ставить ничего не нужно)

Машина сборки — **Ti-Main** (Windows 11), не tibuntu. Всё перечисленное проверено командами, вывод в конце раздела.

| Компонент | Факт |
|---|---|
| JDK | `C:\Program Files\Android\Android Studio\jbr` → `openjdk 25.0.3`, `JAVA_HOME` выставлен |
| SDK | `ANDROID_HOME` = `ANDROID_SDK_ROOT` = `C:\Android\Sdk` |
| Платформы | `platforms/android-36`, `platforms/android-37.0` |
| Build-tools | `35.0.0`, `36.0.0`, `37.0.0`; `cmdline-tools/latest`; лицензии на месте |
| Gradle CLI | **не установлен** — это норма, собирается только через `./gradlew` |
| Gradle distribution | `~/.gradle/wrapper/dists/gradle-9.3.1-bin` уже скачан → wrapper на `gradle-9.3.1` ничего нового не качает |
| Кэш артефактов | `~/.gradle` = 1.9 ГБ; есть AGP `8.13.0`, Kotlin `2.2.20`, KSP `2.2.20-2.0.2`, core-ktx `1.17.0`, activity-compose `1.11.0`, lifecycle `2.9.4`, compose-bom `2025.09.01`, junit `4.13.2` |
| Сеть | `repo.maven.apache.org` → 200, `dl.google.com/.../compose-bom/maven-metadata.xml` → 200 (докачать недостающее можно, версии от этого не «плывут»: они зафиксированы) |
| adb | есть (winget platform-tools), `adb devices` → **пусто**, устройство появится позже |
| git | репозиторий инициализирован, ветка `main`, identity `titeha`, коммит `3bc8a0a`; `git push` исполнителю запрещён |

**Зафиксированные архитектором значения (не выбирать самому):** `minSdk 26`, `compileSdk 36`, `targetSdk 36`,
AGP `8.13.0`, Kotlin `2.2.20`, compose compiler plugin `2.2.20`, Gradle `9.3.1`, `JavaVersion.VERSION_21` /
`JvmTarget.JVM_21`, compose BOM `2025.09.01`, junit `4.13.2`.
Причина `compileSdk 36`, а не `37`: AGP `8.13.0` сертифицирован до 36, на 37 он даёт предупреждение
«compileSdk новее поддерживаемого», а у нас предупреждения приравнены к ошибкам. Переход на 37 — отдельный
шаг с ADR, когда появится AGP, который его поддерживает.

Эталон для сверки структуры проекта (не копировать слепо, там другое приложение):
`W:/Projects/Android/ShiftAlarm` — тот же Gradle 9.3.1, тот же AGP, компилируется на этой машине.
`gradle-wrapper.jar` берётся оттуда (Gradle CLI нет): размер `59203` байта,
`sha256 = e996d452d2645e70c01c11143ca2d3742734a28da2bf61f25c82bdc288c9e637`. Скопированный jar обязан
совпадать по хэшу; jar в репозиторий входит осознанно — это стандартная часть wrapper, а не «зависимость».

`GRADLE_USER_HOME` для проверки чистого клона задавать **без кириллицы** (например `C:\gradle-home-shoppinglist`):
домашний путь `C:\Users\Артемий` работает для обычной сборки (ShiftAlarm собирается), но часть тулинга на
нелатинских путях спотыкается, и искать эту проблему на этапе приёмки незачем.

Вывод проверяющих команд (фрагмент):

```
$ java -version            # через JAVA_HOME JBR → openjdk version "25.0.3" 2026-04-21
$ ls C:/Android/Sdk        # build-tools cmdline-tools emulator fonts licenses platform-tools platforms sources
$ ls C:/Android/Sdk/platforms        # android-36  android-37.0
$ ls C:/Android/Sdk/build-tools      # 35.0.0  36.0.0  37.0.0
$ ls ~/.gradle/wrapper/dists         # gradle-9.3.1-bin
$ adb devices                        # List of devices attached  (пусто)
```

## Микрошаг S1-a — Каркас Android-проекта

**Задание:**

1. Один модуль `app`, пакет и `applicationId` — `ru.titeha.shoppinglist`, Kotlin, Jetpack Compose + Material 3.
   `minSdk 26`; `compileSdk`/`targetSdk` — **точные числа из раздела «Входные данные окружения»** (36/36),
   зафиксированные в `gradle/libs.versions.toml` и `docs/TOOLCHAIN.md`. Формулировка «самый свежий стабильный»
   не является версией. Платформа и build-tools уже стоят (P2 закрыт); в `docs/TOOLCHAIN.md` переносится вывод
   `sdkmanager --list_installed` (команда: `cmd //c "C:\Android\Sdk\cmdline-tools\latest\bin\sdkmanager.bat" --list_installed`
   с `JAVA_HOME` от Android Studio JBR; утилита печатает предупреждение про deprecated — это не ошибка сборки).
   Сборка не должна ничего докачивать `sdkmanager`-ом.
2. Все версии — только через `gradle/libs.versions.toml`. Диапазоны (`+`, `latest`) запрещены; у Compose BOM
   версия указывается явно (BOM без версии = неявный `latest`).
3. Манифест: `android:allowBackup="false"` **осознанно** (финансовые данные семьи не уезжают в Google Drive
   без спроектированной политики экспорта; смена решения — новый ADR + `docs/PRIVACY.md`) и
   `<meta-data android:fullBackupContent>`/`dataExtractionRules` не заводятся, пока выключен сам бэкап.
   Причина — в `docs/TOOLCHAIN.md`, раздел «Резервные копии M0».
4. Зависимости этого шага — минимум для запуска экрана: Compose BOM, `ui`, `material3`, `activity-compose`.
   На каждую — запись в `docs/DEPENDENCIES.md` (версия, зачем, что проверено, вердикт) по `AGENTS.md` §3.
5. Предупреждения = ошибки для основных **и тестовых** исходников Kotlin.
6. Стартовый экран: одна Composable, заголовок из `strings.xml` (только `values/`, русский как дефолт) и номер
   версии сборки. Никакого текста в коде, никаких «TODO-кнопок».
7. Один юнит-тест, проверяющий реальное поведение (например, формирователь подписи версии), чтобы гейту было
   что запускать и чтобы на нём проверить ложную зелёность.
8. `docs/TOOLCHAIN.md`: вывод `./gradlew --version`, версии Gradle/AGP/Kotlin/JDK, `compileSdk`/`minSdk`,
   вывод `sdkmanager --list_installed`, что нужно поставить и как проверить окружение. Отдельный раздел —
   **подпись**: M0 собирается debug-ключом (`~/.android/debug.keystore`), он **привязан к машине сборки**;
   APK с другой машины не встанет поверх (`INSTALL_FAILED_UPDATE_INCOMPATIBLE`) → сборка ведётся на одной
   машине, а при смене машины данные теряются при переустановке. Это записано до того, как станет болью.
9. Коммиты: каркас; документация инструментов (отдельно).

**Проверка:** `./gradlew :app:assembleDebug` → `BUILD SUCCESSFUL`, в логе нет строк `warning:`; APK на месте
(`app/build/outputs/apk/debug/`) и **не коммитится** (`*.apk` в `.gitignore`; `git add` APK — нарушение).
`./gradlew :app:testDebugUnitTest` → минимум 1 пройденный тест. Повторный запуск с нуля
(`./gradlew clean :app:assembleDebug`) → тоже без предупреждений.
`grep -n 'allowBackup' android-app/app/src/main/AndroidManifest.xml` → `"false"`.

## Микрошаг S1-b — Гейт `tools/gate.sh` и его самопроверка

**Задание:**

1. Bash-скрипт `tools/gate.sh`: `set -euo pipefail`, работает из любого каталога (сам переходит в корень
   репозитория), этапы: сборка debug → юнит-тесты → линт. В конце сводка: тестов запущено, упало,
   предупреждений компилятора, предупреждений линта сверх baseline, вердикт.
2. Гейт разбирает XML-отчёты `android-app/app/build/test-results/**/*.xml`: если суммарно тестов **0** — провал
   с сообщением «тесты не запускались». Успехом считается только `>0` тестов и `failures=0, errors=0`.
3. Линт: `:app:lintDebug` с `abortOnError = true`; baseline создаётся один раз на этом шаге и коммитится.
   В baseline — только то, что осознанно принято; маски вида `*` запрещены.
4. Вывод скрипта — русский текст без иероглифов; коды возврата: 0 — всё зелёное, 1 — любая неудача.
5. **`tools/gate-selftest.sh` — самопроверка гейта, обязательна.** Ручные «временно добавил падающий тест»
   не оставляют артефакта: через месяц гейт может тихо возвращать 0, и все последующие шаги будут «зелёными»
   на неработающей проверке. Скрипт делает то же самое механически:
   - копирует репозиторий в `mktemp -d` (или работает в `android-app` с отдельным `GRADLE_USER_HOME`),
   - sabotage 1: добавляет падающий тест → требует от гейта код `1`;
   - sabotage 2: убирает/отключает единственный тест → требует `1` и сообщение «тесты не запускались»;
   - sabotage 3: добавляет предупреждение компилятора → требует `1`;
   - sabotage 4 (деградация самого гейта): подменяет вызов тестов на `true` → требует `1`.
   Если хотя бы один sabotage дал гейту «зелёно» — **`gate-selftest.sh` падает** с указанием сценария.
   Рабочее дерево не трогается (копия), следы саботажа не остаются.
6. Коммиты: гейт; самопроверка (отдельно).

**Проверка:**

1. `tools/gate.sh` → вердикт «зелено», `echo $?` → `0`.
2. `tools/gate-selftest.sh` → `echo $?` → `0` (то есть гейт поймал все четыре саботажа); вывод — в «Результат».
3. Один sabotage прогоняется вручную (на выбор ревьюера) и его вывод прилагается — чтобы самопроверка
   не оказалась самописной подделкой.

## Микрошаг S1-c — Скилл проверки на устройстве

**Задание:**

1. Скопировать `W:/Projects/Android/ShiftAlarm/.pi/skills/shiftalarm-phone/` в
   `.pi/skills/shoppinglist-phone/`; заменить пакет на `ru.titeha.shoppinglist`, путь APK — на наш debug-артефакт;
   проверить, что в скриптах не осталось следов чужого пакета (`grep -ri shiftalarm .pi/skills/` → пусто).
2. Сохранить правило: пустой вывод `adb devices` → скрипт останавливается и сообщает причину, поллинга нет.
3. Перенести правила безопасности устройства: установка **только** `install -r -t`; `uninstall` и `pm clear`
   запрещены (снесут данные семьи); при `INSTALL_FAILED_UPDATE_INCOMPATIBLE` — **стоп и сообщение**, ничего
   не сносить и не «чистить ради эксперимента».
4. Машинно-специфичное (серийник устройства, абсолютный путь к `adb`) — **не в `.pi/skills/**`**: только из
   переменных окружения или `.agent/device/env`. Проверка: `grep -rE '316c01b4|/home/[a-z]+/Android|C:\\Users' .pi/`
   → пусто.
5. Проверить команды: `devices`, `install`, `start`, `stop`, `shot`, `fatal`, `logcat-pkg`.
6. Обновить `SKILL.md` под наш пакет и пути (что делает каждая команда, куда падают скриншоты:
   `.agent/device/`, этот каталог игнорируется git).
7. Коммит: один.

**Проверка:** `devices` → непустой serial; `install` → установка без ошибок; `start` → приложение открыто;
`shot` → PNG в `.agent/device/`, на нём **наш** экран; `fatal` → пусто.

## Приёмка шага

Предусловие приёмки: **P1 выполнен** (git инициализирован человеком, есть первый коммит) — иначе пункт
«чистая копия» невыполним и его нельзя «заменить копированием каталога».

- [ ] тест краснел до правки (вывод в «Результате»)
- [ ] `tools/gate.sh` зелёный **и** `tools/gate-selftest.sh` зелёный (все четыре саботажа пойманы) — ядро приёмки
- [ ] предупреждений компилятора 0; линт чист сверх baseline
- [ ] `docs/TOOLCHAIN.md` и `docs/DEPENDENCIES.md` заполнены, вердикт по каждой зависимости
- [ ] на чистой копии репозитория гейт зелёный: `git clone file:///<путь> <tmp>` + **отдельный**
      `GRADLE_USER_HOME`, иначе кэш рабочего каталога маскирует отсутствие сети и незакоммиченные файлы
- [ ] `git status` пуст после коммитов; в индекс не попали APK, `.gradle/`, `local.properties`,
      `.agent/device/**` (скриншоты игнорируются намеренно)
- [ ] `allowBackup="false"`, причина в `docs/TOOLCHAIN.md`
- [ ] скриншот с устройства подтверждает запуск (лежит в `.agent/device/`)
- [ ] статусы S1-a/S1-b/S1-c обновлены в `tasks/INDEX.md`

## Ревью (что смотрит ревьюер)

- Версии закреплены точечно; `+`, `latest`, `dynamic` нет нигде (проверить `grep`).
- `allWarningsAsErrors` действительно действует на тестовые исходники (проверить намеренным предупреждением),
  а не только на основных.
- Гейт вызывает тесты, а не только сборку: видно в выводе число тестов; разбор XML не «всегда правда».
- Baseline линта точечный: в нём нет `*` и нет правил, заглушающих корректность (`MissingPermission`, `NewApi`
  в baseline — подозрение, требовать объяснения).
- `applicationId` и пакет совпадают; подпись debug не закоммичена; `local.properties` не в репозитории.
- В скилле нет остатков чужого проекта; `stop`-поведение без устройства сохранено.
- Нет ни одной строки пользователя вне `strings.xml`; нет зависимостей сверх заявленного минимума.
- В `DEPENDENCIES.md` по каждой зависимости есть **вердикт**, а не просто название.
- Бинарные проверки (команда → ожидаемый результат, а не «на глаз»):
  `grep -rn 'runCatching { *}' android-app/app/src` → пусто; `grep -rn 'catch (_: Throwable)'` → пусто;
  `find android-app -name '*.kt' -exec wc -l {} + | awk '$1>250'` → пусто;
  `grep -rnE '"[А-Яa-я][^"]*"' android-app/app/src/main/java --include='*.kt'` → пусто (текст только в ресурсах);
  `grep -rn 'allowBackup' android-app/app/src/main/AndroidManifest.xml` → `false`.
- Ревьюер указывает в отчёте **модель и семейство** и сверяет с колонкой `tasks/INDEX.md` (`docs/EXECUTION.md` §1.1).

## Критика (что ломает критик)

- Что будет, если запустить `tools/gate.sh` из подкаталога `android-app/` или из другого диска?
- Что будет, если `ANDROID_HOME` не задан или adb не в PATH: сообщение внятное или стектрейс?
- Устройство в состоянии `unauthorized` / `offline` — скилл ждёт вечно или останавливается?
- Скриншот при выключенном экране: пустой PNG принимается как «работает»?
- Гейт на машине без кэша Gradle (первая сборка): понятно ли, что нужна сеть, и не падает ли он двусмысленно?
- Другая версия JDK, чем в `TOOLCHAIN.md`: сборка падает с объяснением или с непонятной ошибкой?
- Если тесты есть, но все в одном классе и он не компилируется — гейт красный или «зелёный по умолчанию»?
- Что попадает в git при невнимательном `git add .` после установки APK и снятия скриншотов?

## Стоп-условия

- Нет Android SDK/JDK или `adb` не видит устройство → S1-c в `blocked` с текстом ошибки, S1-a/S1-b продолжаются.
- Требуется зависимость сверх заявленного минимума → стоп, вопрос.
- Проверка не воспроизводится на чистой копии → стоп: проблема окружения, а не кода, решает архитектор.

## Результат (заполняет исполнитель)

- Дифф (5 файлов, все из «Можно трогать»):
  - `android-app/app/build.gradle.kts` — `buildFeatures { buildConfig = true }` (внутри уже был `compose = true`);
  - `android-app/app/src/main/java/ru/titeha/shoppinglist/MainActivity.kt` — `versionName = BuildConfig.VERSION_NAME`
    (вместо `ai.packageName`); `BuildConfig` в том же пакете, импорт не нужен;
  - `android-app/app/src/test/java/ru/titeha/shoppinglist/BuildConfigContractTest.kt` — **новый** тест (JUnit4,
    без Robolectric и новых зависимостей): `versionNameIsRealVersion` + `versionNameIsNotPackageName`;
  - `tasks/INDEX.md` — обновлё строка `S1-a` (см. отдельный коммент); «Результат» карточки сюда не дублирую;
  - `tasks/M0-S1-skeleton.md` — этот раздел «Результат» (был пуст).
- Команды и вывод.
  Окружение (Linux, ti-kubuntu): `ANDROID_HOME=$HOME/Android/Sdk`, JDK 21 через
  `~/.gradle/gradle.properties` (`org.gradle.java.installations.paths`), Gradle 9.3.1, AGP 8.13.0.

  «Было красно» — первый запуск **только что добавленного теста, до любых правок**:
  ```
  > Task :app:compileDebugUnitTestKotlin FAILED
  e: .../BuildConfigContractTest.kt:17:31 Unresolved reference 'BuildConfig'.
  e: .../BuildConfigContractTest.kt:23:25 Unresolved reference 'BuildConfig'.
  e: .../BuildConfigContractTest.kt:23:53 Unresolved reference 'BuildConfig'.

  FAILURE: Build failed with an exception.
  * What went wrong:
  Execution failed for task ':app:compileDebugUnitTestKotlin'.
     > Compilation error. See log for more details

  BUILD FAILED in 17s
  22 actionable tasks: 22 executed
  ```
  (в коммите этот же кусок приведён дословно; пути в нём сокращены для читаемости, суть дословна).

  После правок (сборка + тесты):
  ```
  $ ./gradlew :app:assembleDebug :app:testDebugUnitTest --console=plain
  > Task :app:compileDebugUnitTestKotlin
  > Task :app:testDebugUnitTest
  > Task :app:assembleDebug
  BUILD SUCCESSFUL in 17s
  45 actionable tasks: 27 executed, 18 up-to-date
  $ grep -c 'warning:' <лог>   # -> 0
  ```
  Чистая сборка с нуля (`./gradlew clean :app:assembleDebug :app:testDebugUnitTest`) → `BUILD SUCCESSFUL`,
  `warning:` = 0. `BuildConfig.java` сгенерирован:
  `VERSION_NAME = "1.0.0"`, `APPLICATION_ID = "ru.titeha.shoppinglist"` (различаются → тесты проходят).
  Итог тестов (XML `app/build/test-results/testDebugUnitTest/*.xml`):
  `BuildInfoTest` tests=2 failures=0 errors=0; `BuildConfigContractTest` tests=2 failures=0 errors=0.
  APK на месте: `app/build/outputs/apk/debug/app-debug.apk` (10 МБ), в git не индексируется.

- Сознательно не сделано:
  - Не трогал версии/зависимости/плагины/`libs.versions.toml`/`settings.gradle.kts`/`shared/**` — всё запрещено карточкой;
  - Не добавлял новые зависимости (тест — чистый JUnit4, уже был в кэше); запись в `docs/DEPENDENCIES.md` не нужна;
  - Не запускал `gate.sh`/`lint` — это микрошаг S1-b, не в скопе этой карточки;
  - Не ставил статус `done`/`accepted` в `INDEX.md` (ждёт ревью архитектора); не делал `git push/--amend/rebase`;
  - Не проверял на устройстве (P3 blocked — нет adb-устройства); проверка — юнит-тесты + сборка.
- Расхождения карточки с реальностью / находки:
  - В `EXECUTOR.md` написано «AGP 9 по умолчанию выключил BuildConfig», на деле в проекте AGP **8.13.0**.
    Эмпирически: `BuildConfig` не генерировался (`Unresolved reference` до правки) → генерация реально выключена
    и включение `buildConfig = true` необходимо. Формулировка в карточке про «AGP 9» неточна, на результат не влияет.
  - В чек-листе проверок карточки «3 теста: BuildInfoTest 2 + BuildConfigContractTest 1», но в новом тесте 2 метода
    (два разных контракта: настоящая версия и защита от подмены). Итого 4 зелёных теста — больше заявленного.
- Вопросы:
  - `EXECUTION.md §1.1`: журнал исполнения ждёт от пользователя подтверждения ролей/даты приёмки (см. `INDEX.md`).
  - Сменить формулировку «AGP 9» на фактическую в `EXECUTOR.md` или оставить как есть?

### S1-b — Гейт `tools/gate.sh` и самопроверка `tools/gate-selftest.sh`

- Дифф (4 файла, все из «Можно трогать»):
  - `tools/gate.sh` — **новый**: `set -euo pipefail`, сам переходит в корень репозитория; обёртка
    `gradle()` вызывает `./gradlew --project-dir android-app` (Gradle-проект живёт в `android-app/`,
    иначе Gradle отказывает); 4 этапа — `assembleDebug` → `testDebugUnitTest` → `lintDebug` → локализация;
    разбирает XML-отчёты тестов и отчёт линта, сводка и вердикт на русском.
  - `tools/gate-selftest.sh` — **новый**: 4 саботажа (падающий тест / ноль тестов / предупреждение
    Kotlin `/capitalize` / подмена вызова тестов на `true`), гоняет гейт в копии (`mktemp -d`, копируя
    в неё `gate.sh`); на каждом саботаже требует от гейта красный (код 1), иначе сам падает.
  - `android-app/app/build.gradle.kts` — только блок `lint { baseline = file("lint-baseline.xml")
    abortOnError = true }` (разрешено карточкой «только блоком lint {}»);
  - `android-app/app/lint-baseline.xml` — **новый**, committed один раз (`type="baseline"`, по принятым
    предупреждениям). Статус `INDEX.md` и этот раздел обновлены.
- Команды и вывод. Окружение (Windows 11, git-bash, Ti-Main): `JAVA_HOME`=JBR 25,
  `ANDROID_HOME=C:\Android\Sdk`, Gradle 9.3.1, AGP 8.13.0, Kotlin 2.2.20. Сборочный JDK 21 — только
  в кэше `~/.gradle/jdks/eclipse_adoptium-21-amd64-windows.2`.

  Гейт на рабочем дереве → ЗЕЛЁНЫЙ, `echo $?` → `0`:
  ```
  $ tools/gate.sh
  ─────────────── [1/4] assembleDebug ─────────────── ... BUILD SUCCESSFUL
  ─────────────── [2/4] testDebugUnitTest ───────────────
  СВОДКА:
    тестов запущено:        4
    сбоев тестов:           0
    ошибок тестов:          0
    предупреждений Kotlin:  0
    предупреждений линта:   0 (сверх baseline)
  РЕЗУЛЬТАТ: ЗЕЛЁНЫЙ (gate passes)
  ```

  Самопроверка → `echo $?` → `0` (гейт поймал все четыре саботажа, вывод в «Результат»):
  ```
  $ tools/gate-selftest.sh
  FAIL: тесты: 1 сбоев / 0 ошибок (нужно 0)          # sabotage 1 — падающий тест
  FAIL: тесты: нет XML-отчётов в .../testDebugUnitTest (нужен хотя бы один)  # sabotage 2 — ноль тестов
  FAIL: предупреждений Kotlin: 1 ... capitalize()     # sabotage 3 — warning
  FAIL: тесты: тесты не запустились                 # sabotage 4 — подмена на `true`
  OK: все 4 саботажа гейт отработал как красные (код 1).
  ```

  Приёмка «один саботаж вручную» (п.3 карточки) — не на рабочем дереве, а через поддельный гейт
  (stub, всегда `exit 0`): `gate-selftest.sh` на нём пошёл КРАСНЫМ на всех 4 саботажах
  (`echo $?` → `1`), то есть самопроверка не «самописная»: при обходе гейта она ловит обход.

  Приёмка «чистая копия» (свежий `git clone file://<реп>` в некириллический путь + отдельный чистый
  `GRADLE_USER_HOME`, кэш Gradle-дистрибутива засеян из `~/.gradle/wrapper/dists/`, JDK 21 из
  `~/.gradle/jdks/`, `JAVA_HOME`→JDK21) → гейт ЗЕЛЁНЫЙ:
  ```
  СВОДКА:
    тестов запущено:        4    сбоев: 0    ошибок: 0
    предупреждений Kotlin:  0    предупреждений линта: 0 (сверх baseline)
  РЕЗУЛЬТАТ: ЗЕЛЁНЫЙ (gate passes)
  ```

  `git status` пуст до и после `gate-selftest.sh` (следов SLWS/GUH-каталогов не остаётся).
- Сознательно не сделано:
  - Не трогал версии/зависимости/плагины/`libs.versions.toml`/`settings.gradle.kts`/`shared/**` —
    всё запрещено карточкой; новых зависимостей нет, запись в `docs/DEPENDENCIES.md` не нужна;
  - В `build.gradle.kts` добавлен только блок `lint {}` (разрешено); `abortOnWarning` не использовался
    (недействительное свойство в AGP 8.13.0, проверено);
  - Бейслайн линта — через `lint { baseline = ... }` в `build.gradle.kts`, а не флаг командной строки
    (`--lint-baseline` недоступен в AGP 8.13.0);
  - Статус `done`/`accepted` в `INDEX.md` ставит архитектор; не делал `git push/--amend/rebase`;
  - Не проверял на устройстве (P3 blocked — нет adb-устройства); gate устройство не касается.
- Расхождения карточки с реальностью / находки:
  - Карточка/бриф: «AGP 9» (факт 8.13.0). `--lint-baseline` из справки Gradle/AGP отсутствует в 8.13.0 →
    бейслайн через `lint {}`;
  - Чистая `GRADLE_USER_HOME` не содержит сборочный JDK 21: Gradле ищет toolchain в
    `GRADLE_USER_HOME/jdks`, но вручную скопированный provisioned-JDK там не определяется. В чистом
    запуске `JAVA_HOME` указывают на копию `~/.gradle/jdks/eclipse_adoptium-21-amd64-windows.2` (зафиксено
    в `docs/TOOLCHAIN.md`). Это ограничение окружения, а не гейта — на рабочем дереве (`JAVA_HOME`=JBR 25)
    toolchain 21 берётся из кэша без доп. действий.
- Вопросы:
  - Формат имени provisioned-JDK (`eclipse_adoptium-21-amd64-windows.2`, с `.2`) и отсутствие определения
    вручную скопированного JDK в чистом `GRADLE_USER_HOME/jdks` — удобно бы задокументировать или
    настроить toolchain-репозиторий, чтобы чистая сборка не зависела от `JAVA_HOME`→JDK21.
