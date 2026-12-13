# Итерация 2 шага S1-a: дефект `versionName` — карточка исполнителя

Прочитать перед работой: `AGENTS.md` (корень), `docs/DEV_RULES.md`, карточку `tasks/M0-S1-skeleton.md`
(шаг S1-a). Этот файл — дополнение к карточке, не замена. Расширять скоуп запрещено.

## Суть дефекта (найден архитектором на приёмке 2026-12-11, не исправлен до сих пор)

`android-app/app/src/main/java/ru/titeha/shoppinglist/MainActivity.kt:17` передаёт
`versionName = ai.packageName`. На экране показывается имя пакета `ru.titeha.shoppinglist` вместо
номера версии. Требование карточки S1-a п.6: экран показывает `brand`, **номер версии** и debug-флаг.

## Что сделать (ровно это, ничего сверх)

1. `android-app/app/build.gradle.kts`: в `android { }` включить
   `buildFeatures { buildConfig = true }` (AGP 9 по умолчанию выключил BuildConfig).
2. Новый тест `android-app/app/src/test/java/ru/titeha/shoppinglist/BuildConfigContractTest.kt`
   (JUnit4, без Robolectric и новых зависимостей):
   - `assertEquals("1.0.0", BuildConfig.VERSION_NAME)` — версия настоящая;
   - `assertNotEquals(BuildConfig.APPLICATION_ID, BuildConfig.VERSION_NAME)` — защита от подмены
     версии пакетом (ровно этот дефект).
3. **Сначала тест, потом правка** (требование «было красно», §1 AGENTS.md):
   - добавить только тест → `./gradlew :app:testDebugUnitTest` → **красный** (нерезолвнутый
     `BuildConfig`, развёрнутый прогон `--console=plain`);
   - **дословно** сохранить вывод красноты (кусок с `:app:compileDebugUnitTestKotlin FAILED` и
     `Unresolved reference`) — он пойдёт в коммит и в «Результат» карточки;
   - затем правки 1 и 4 → тест зелёный.
4. `MainActivity.kt`: `versionName = BuildConfig.VERSION_NAME` (тот же пакет, импорт не нужен).
5. Перезапустить: `./gradlew :app:assembleDebug :app:testDebugUnitTest --console=plain` →
   BUILD SUCCESSFUL; предупреждений компилятора (`warning:`) — ноль; тесты `BuildInfoTest` 2/2 +
   `BuildConfigContractTest` зелёные (овошки XML отчётов из `app/build/test-results/`).
6. Заполнить раздел **«Результат»** карточки `tasks/M0-S1-skeleton.md` (он пуст): что сделано,
   команды, дословные куски «было красно» и «стало зелёно», что сознательно не сделано.
7. Обновить строку `S1-a` в `tasks/INDEX.md`: `review 2026-12-13 (iter2: дефект исправлен, ждёт
   ревью)` — статус `done`/`accepted` **не** ставить.
8. Коммит: `app: versionName из BuildConfig (S1-a, итерация 2)`, в теле — команды проверок и
   дословные фрагменты красного/зелёного вывода. `git push`/`--amend`/`rebase` — запрещены.

## Можно трогать (только это)

- `android-app/app/build.gradle.kts`
- `android-app/app/src/main/java/ru/titeha/shoppinglist/MainActivity.kt`
- `android-app/app/src/test/java/ru/titeha/shoppinglist/BuildConfigContractTest.kt` (новая)
- `tasks/INDEX.md` (только строка S1-a и Журнал исполнения, если попросят)
- `tasks/M0-S1-skeleton.md` (только раздел «Результат» шага S1-a)

Запрещено: `docs/**`, версии, зависимости, плагины, `settings.gradle.kts`, `gradle/libs.versions.toml`,
`shared/**`, остальной код. Тест — не @Ignore, заглушки не пишем.

## Где запускать

Основная среда — Windows (Ti-Main): `gradlew.bat ...`. Linux (ti-kubuntu) подготовлен со 2026-12-13:
`ANDROID_HOME=~/Android/Sdk` (в `.bashrc`), JDK 21 через `~/.gradle/gradle.properties`
(`org.gradle.java.installations.paths`), platform `android-36` установлен.

## Стоп-условия

Любое отклонение от карточки, нужная зависимость/версия, сборка требует sdkmanager, две неудачи на
одном микрошаге, непонятное поведение плагина — стоп, вопрос, откат.

## Проверки (приложить к отчёту дословно)

- [ ] вывод красного прогона до правки (нерезолвт `BuildConfig` или `FAILED` теста);
- [ ] вывод зелёного `:app:testDebugUnitTest` (3 теста: BuildInfoTest 2 + BuildConfigContractTest 1);
- [ ] вывод `:app:assembleDebug` BUILD SUCCESSFUL, `warning:` в логе — 0 (`grep -c 'warning:'` → 0);
- [ ] `grep -n 'versionName' MainActivity.kt` → `BuildConfig.VERSION_NAME`;
- [ ] `grep -n 'buildConfig' app/build.gradle.kts` → `buildConfig = true`;
- [ ] diff коммита: ровно 5 файлов из «Можно трогать» (build.gradle.kts, MainActivity.kt,
      новый тест, строка INDEX, раздел «Результат» карточки).
