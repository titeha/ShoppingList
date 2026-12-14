# Карта задач

Одна карточка = один **шаг** = 1–3 микрошага = 1–3 коммита. Микрошаг внутри карточки — минимальная единица
«тест → правка → проверка → коммит». Ревью и критика пишутся на уровне шага.

Формат карточки — `tasks/TEMPLATE.md`. Как исполняется и кто что делает — `docs/EXECUTION.md`.
Требования к коду, зависимостям и коммитам — `AGENTS.md`, `docs/DEV_RULES.md`.

**Статусы:** `pending` → `in_progress` → `review` → `accepted`; отдельно `blocked` (с причиной) и `deferred`
(осознанно отложено, ссылка на причину).

## Предусловия M0 (делает человек, не исполнитель)

| # | Что | Статус |
|---|---|---|
| P1 | `git init` в `W:/Projects/products/ShoppingList`, первая настройка имени/email, `.gitignore` в первом коммите | completed 2026-12-09: `git init -b main`, коммит `3bc8a0a` (21 файл, только текст), identity `titeha`, рабочее дерево чистое; remote подключаешь ты |
| P2 | Android SDK + JDK + Gradle на Ti-Main. Именно **платформа** `platforms/android-<N>` и **build-tools**,
      а не только `platform-tools`: вывод `sdkmanager --list_installed` перенести в `docs/TOOLCHAIN.md`
      (микрошаг S1-a) | completed 2026-12-09: ничего ставить не нужно — `C:\Android\Sdk`:
      `platforms/android-36`, `build-tools/36.0.0`, `cmdline-tools/latest`, лицензии на месте;
      JDK 25 (JBR Android Studio), Gradle 9.3.1 и AGP 8.13.0 уже в кэше `~/.gradle` (следы ShiftAlarm).
      Полный вывод — во входных данных карточки `M0-S1-skeleton.md` |
| P3 | Тестовое устройство подключено по adb, `adb devices` показывает serial | blocked: пользователь не дома.
      `adb devices` → пусто (проверено 2026-12-09). Блокирует только S1-c и скриншотные проверки; S1-a, S1-b,
      S2 и тесты ViewModel выполняются без устройства |
| P4 | Калибровка моделей (E1–E3 из `docs/EXECUTION.md` §3) — до неё исполнителю только класс S, ревью руками архитектора. Наблюдения оператора (роли моделей, слабости) записаны в §3.2 — калибровки не заменяют | pending |
| P5 | Внешний аудит принят/разобран (`docs/AUDIT_REQUEST.md`, отчёт в `.agent/audits/`) | completed |

Отчёт аудита получен 2026-12-09 (`claudehub/claude-opus-5`), разобран построчно; разбор и отказные решения —
`.agent/audits/2026-12-09-m0-triage.md`. Выводы, изменчившие документы: противоречие по `DEPENDENCIES.md`
в S1, самопроверка гейта (`tools/gate-selftest.sh`), `qty` целое, TLS в LAN как свой CA (ADR-0006),
`allowBackup=false` (ADR-0007), переоценка переиспользования `internal/queue` (ADR-0015), определение
«семейства моделей» (`docs/EXECUTION.md` §1.1).

## M0.1 — список, которым пользуются каждый день

| ID | Микрошаг | Карточка | Зависит | Класс | Статус | Чем проверяется |
|---|---|---|---|---|---|---|
| S1-a | Каркас Android-проекта, нуль предупреждений, фиксация инструментов | `M0-S1-skeleton.md` | P1,P2 | S | accepted 2026-12-14 (итерация 2, коммит 10e04da; история: возврат 2026-12-11 — пуст журнал исполнения, отчёт критика не закоммичен, дефект `versionName = ai.packageName` — см. план 2026-12-11): `assembleDebug` + `testDebugUnitTest` BUILD SUCCESSFUL, предупреждений 0; тест 2/2 (red до правки — 1 failure); APK 10 МБ; allowBackup=false; экран (compose) + BuildInfoTest; docs/TOOLCHAIN.md, docs/DEPENDENCIES.md; карточка, docs, статус — 3 коммита |`./gradlew clean :app:assembleDebug :app:testDebugUnitTest` → BUILD SUCCESSFUL, предупреждений 0; APK в `app/build/outputs/apk/debug/app-debug.apk`. 2026-12-11 замечания ревьюера `audits/2026-12-10-s1a-review.md` исправлены (коммит 70364ff): buildVersionLabel — шаблон String.format вместо склейки (BRAND-константа), debug-тег и заголовок экрана из resources, заголовок из stringResource(R.string.app_name) вместо literal „app_name“; удалён dead-ресурс home_title, isDebug из FLAG_DEBUGGABLE; red→green проверен (2/2). 2026-12-13 перепроверка (ti-kubuntu): НЕ принято — дефект versionName не исправлен (`git diff 8760c16..HEAD -- android-app/` пусто, `MainActivity.kt:17` `versionName = ai.packageName`), итерация исполнителя не выполнялась; «Результат» карточки пуст, verbatim «было красно» отсутствует; журнал исполнения ждёт от пользователя модели/семейства трёх ролей; отчёт критика закоммичен `audits/2026-12-11-s1a-verification.md`; механика зелёная (allowBackup, кириллица-греп UTF-8, sha256 wrapper, APK вне индекса) — детали в журнале плана 2026-12-13); 2026-12-13 iter2 (EXECUTOR.md): дефект versionName исправлен — MainActivity передаёт BuildConfig.VERSION_NAME, в build.gradle.kts buildFeatures.buildConfig = true, новый BuildConfigContractTest (2/2) + BuildInfoTest (2/2) зелёные, `:app:assembleDebug :app:testDebugUnitTest` BUILD SUCCESSFUL, `warning:` = 0, чистая сборка воспроизводима, APK (`app-debug.apk`, 10 МБ) вне индекса; «Результат» карточки M0-S1-skeleton заполнен, verbatim «было красно» (Unresolved reference 'BuildConfig') приложен; статус review (не done/accepted), ждёт ревью архитектора; git push/--amend/rebase не выполнялись. 2026-12-14 приёмка архитектора (Ti-Main, Windows): **accepted** — `git show --stat 10e04da` = ровно 5 файлов; `MainActivity.kt:17` `BuildConfig.VERSION_NAME`, `build.gradle.kts:30` `buildConfig = true`; на Windows `:app:assembleDebug :app:testDebugUnitTest --rerun` → BUILD SUCCESSFUL, тесты 4/4 (BuildInfoTest 2 + BuildConfigContractTest 2, failures=0 errors=0), `warning:` = 0; бейдж APK `versionName='1.0.0'` (aapt2 36.0.0); кириллица-греп UTF-8 пуст; отчёты ревьюера/критика закоммичены (`audits/2026-12-13-s1a-iter2-review.md`, `audits/2026-12-14-s1a-iter2-critique.md`). Миноры (не блокеры): формулировка брифа «AGP 9» (факт 8.13.0 — файл раунда остаётся историей); чек-лист «3 теста» → фактически 4; «warning: = 0» понимать как «ноль предупреждений компилятора Kotlin» (JVM/Gradle `WARNING:` вне охвата `allWarningsAsErrors` — спецификация гейта S1-b это уже учитывает); привязка версии к экрану — проверка на S1-c (P3) |
| S1-b | Гейт `tools/gate.sh` + **самопроверка** `tools/gate-selftest.sh` | `M0-S1-skeleton.md` | S1-a | S | accepted 2026-12-14 (Ti-Main, Windows): `tools/gate.sh` → ЗЕЛЁНЫЙ, `echo $?`=0; `tools/gate-selftest.sh` → `echo $?`=0 (все 4 саботажа пойманы); предупреждений Kotlin 0, линт чист сверх `lint-baseline.xml`; приёмка «чистая копия»: свежий `git clone file://<реп>` (некириллический путь) + отдельный чистый `GRADLE_USER_HOME` + `JAVA_HOME`→JDK21 (`~/.gradle/jdks/eclipse_adoptium-21-amd64-windows.2`) → гейт ЗЕЛЁНЫЙ, тестов 4, 0 сбоев/ошибок. Коммиты: `051b18e gate: tools/gate.sh и бейслайн для lintDebug`, `261bb07 selftest: tools/gate-selftest.sh`. `git status` пуст до и после selftest (следов SLWS/GUH нет). Проверки: `gate.sh`/`gate-selftest.sh` (verbatim ниже), чистый клон (верbatim ниже) |
| S1-c | Скилл устройства (перенос из ShiftAlarm) | `M0-S1-skeleton.md` | S1-a,P3 | S | blocked: P3 (нет устройства) | install + launch + скриншот; пустой список устройств = стоп |
| S2-a | Схема Room v1 (`list`, `list_item`) + миграция + экспорт схемы | `M0-S2-schema.md` | S1-b | S | pending | тест миграции пусто→v1, файл схемы в репозитории |
| S2-b | `Clock` + репозиторий: состояния отметки, `bought_qty`, порядок, мягкое удаление | `M0-S2-schema.md` | S2-a | M | pending | тесты репозитория на границах (см. карточку) |
| S3-a | Экраны: список списков, создание/переименование/удаление | `M0-S3-screens.md` | S2-b | S | pending | тесты ViewModel + скриншоты с устройства |
| S3-b | Карточка позиции: свёрнутая/раскрытая, добавление, 4 состояния отметки, `bought_qty`, заметка | `M0-S3-screens.md` | S3-a | M | pending | тесты ViewModel, «3/5» при частичной покупке |
| S3-c | Ручные проверки на устройстве: авиарежим, убийство процесса, 500 позиций, псевдо-локаль | `M0-S3-screens.md` | S3-b | S | pending | сценарии карточки + скриншоты в `.agent/device/` |
| S4-a | Эргономика ежедневного использования: быстрое добавление, счётчик, очистка купленных, тема через токены, слой настроек | `M0-S4-ergonomics.md` | S3-c | S | pending | тесты + устройство; ни одной hex-константы в компонентах |
| G1 | Цикл обратной связи: 2 недели ежедневного использования | `M0-G1-feedback.md` | S4-a | — (человек) | pending | `docs/FEEDBACK-M0.md` со списком претензий |

## M0.2 — цена за базовую единицу (₽/кг)

| ID | Микрошаг | Карточка | Зависит | Класс | Статус | Чем проверяется |
|---|---|---|---|---|---|---|
| S5-a | Спецификация единиц: семейства, базовые, округление, отображение, «нет данных» | `M0-S5-units.md` | G1 | M | pending | спецификация прочитана ревьюером, противоречий с `DATA_MODEL.md` §7 нет |
| S5-b | `shared/testdata/unit_price.jsonl` — векторы ожидаемых результатов | `M0-S5-units.md` | S5-a | M | pending | векторы покрывают все случаи из S5-a, включая «нет фасовки» и «2×250 г» |
| S5-c | Парсер фасовки (`pack_raw` → размер/единица/количество) | `M0-S5-units.md` | S5-b | M | pending | тесты по векторам; нераспознанное → `null`, без догадок |
| S6-a | Миграция v2 + чистая функция расчёта + golden-тест | `M0-S6-unit-price.md` | S5-c | M | pending | golden-файл проходит целиком; миграция на дампе с данными |
| S6-b | Секция «фасовка и цена» в карточке: ввод, ₽/кг, авто ₽/100 г | `M0-S6-unit-price.md` | S6-a | S | pending | тесты ViewModel + скриншот; при неизвестной фасовке числа нет |
| S6-c | Пересчёт и кэш `price_per_base`, идемпотентность | `M0-S6-unit-price.md` | S6-b | M | pending | повторный пересчёт не меняет значения; правка фасовки пересчитывает |

Файлы карточек написаны: `M0-S1-skeleton.md`, `M0-S2-schema.md`. Остальные в таблице — план карточек:
файл заводится непосредственно перед шагом (см. «После M0» и правило ниже), ID и зависимости уже зафиксированы.

## Журнал исполнения (заполняется при приёмке шага)

Без этой строки шаг не становится `accepted` (`docs/EXECUTION.md` §1.1): семейства исполнителя и ревьюера
обязаны различаться.

| Шаг | Исполнитель (модель/семейство) | Ревьюер (модель/семейство) | Критик (модель/семейство) | Дата приёмки |
|---|---|---|---|---|
| S1-a | Ornith-1.5-35B-A3B / ornith (раунд 1: Ornith-1.5-9B) | GLM-4.7-Flash / glm | DeepSeek-v4-Flash / deepseek | 2026-12-14 |

Данные журнала — со слов пользователя 2026-12-13 (архитектор не присутствовал при запуске ролей;
самодекларации отчётов сверять с этой строкой). Модели локальные; семейства различаются
(ornith / glm / deepseek) — требование EXECUTION §1.1 выполнено; `glm` добавлен в перечень §1.1.
Классы до калибровки P4 условно S; S1-a — класс S. Дата приёмки ставится архитектором.

## После M0

Карточки этапов M1 и дальше заводятся **перед** этапом, а не заранее: требования уточнятся обратной связью G1.
Готовые области: синхронизация (`docs/DATA_MODEL.md` §5), справочник и `price_observation` (M2), чеки (M3),
публичный вход с гейтом защиты (M3.5), аналитика (M4).

## Как заводить новые карточки

1. Новый кусок работы, не влезший в существующий шаг, — отдельная карточка, а не «допилим по ходу».
2. Дефекты — `tasks/BUGS/BUG-NNN-<slug>.md` (шаблон в `tasks/TEMPLATE.md`, раздел «Баг»), обязательно с
   воспроизведением и красным тестом или скриншотом.
3. Любая карточка обязана содержать: зачем, можно трогать / нельзя, микрошаги с проверками, приёмку,
   чек-лист ревьюера, сценарии критики, стоп-условия.
4. Изменение приёмочных условий после начала работы — только через запись в плане и, если это решение по
   архитектуре, через ADR.
