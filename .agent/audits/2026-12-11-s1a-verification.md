# Верификация S1-a: проверка гипотез ложной зелёности

**Дата:** 2026-12-11
**Задача:** найти, как «зелёный» результат S1-a оказывается ложным
**Режим:** только чтение (команды запускались, файлы не правились)
**Контекст:** S1-a принят как `accepted` (коммит `8760c16`), но есть подозрение,
что сборка/тесты зеленеют не по существу.

---

## Гипотеза 1: Тесты реально запускаются или ноль тестов проходит как успех

**Сценарий:** `./gradlew clean :app:testDebugUnitTest --no-daemon --console=plain`

**Вывод:** `BUILD SUCCESSFUL in 17s, 25 actionable tasks: 25 executed`

**XML-отчёт (`app/build/test-results/testDebugUnitTest/TEST-ru.titeha.shoppinglist.BuildInfoTest.xml`):**
```xml
<testsuite name="ru.titeha.shoppinglist.BuildInfoTest"
           tests="2" skipped="0" failures="0" errors="0"
           timestamp="2026-12-11T06:11:38.057Z">
  <testcase name="debugTagIsAppended" classname="ru.titeha.shoppinglist.BuildInfoTest" time="0.002"/>
  <testcase name="releaseHasNoTag"    classname="ru.titeha.shoppinglist.BuildInfoTest" time="0.0"/>
</testsuite>
```

**Вердикт: ✅ НЕ ложная.** 2 теста, 0 failures, 0 errors, свежий таймстамп после `clean`.
Сценарий «0 тестов = успех» не воспроизводится — тесты есть и запускаются.
*Примечание:* гейт S1-b (защита от нуля тестов) ещё не реализован (статус `pending`),
но для самого S1-a это не требуется.

---

## Гипотеза 2: allWarningsAsErrors действует, предупреждения не подавлены

**Сценарий:**
```
grep -rn 'allWarningsAsErrors' android-app/
grep -rn '@Suppress\|@OptIn\|@file:Suppress' android-app/app/src/
find android-app -name 'lint.xml' -o -name 'lint-baseline*'
```

**Вывод:**
- `android-app/app/build.gradle.kts:41: allWarningsAsErrors = true` — стоит в
  `kotlin { compilerOptions { } }`, покрывает **основные и тестовые** исходники.
- `@Suppress`, `@OptIn`, `@file:Suppress` — **0 вхождений**.
- `lint.xml`, `lint-baseline` — не существует (появится в S1-b).
- `./gradlew :app:compileDebugKotlin` → 0 warning, 0 error.
- `./gradlew :app:compileDebugUnitTestKotlin` → 0 warning, 0 error.

Единственные warning'и в логе — инфраструктурные Gradle (deprecated multi-string notation
в AGP, toolchain auto-provisioning, native-access). Они **не от компилятора** и `allWarningsAsErrors`
их не ловит — это нормальное поведение.

**Вердикт: ✅ НЕ ложная.** Предупреждения не подавлены. Kotlin-компилятор выдаёт 0 warning.

---

## Гипотеза 3: compileSdk/версии не «поплыли» относительно libs.versions.toml

**Сценарий:** сверка `app/build.gradle.kts` vs `gradle/libs.versions.toml` vs `gradle-wrapper.properties`

| Параметр | build.gradle.kts | libs.versions.toml / wrapper | Задано в карточке | Совпадает? |
|---|---|---|---|---|
| compileSdk | 36 | — | 36 | ✅ |
| targetSdk | 36 | — | 36 | ✅ |
| minSdk | 26 | — | 26 | ✅ |
| AGP | — | 8.13.0 | 8.13.0 | ✅ |
| Kotlin | — | 2.2.20 | 2.2.20 | ✅ |
| Gradle | — | 9.3.1 | 9.3.1 | ✅ |
| Compose BOM | — | 2025.09.01 | 2025.09.01 | ✅ |
| JUnit | — | 4.13.2 | 4.13.2 | ✅ |
| activity-compose | — | 1.11.0 | 1.11.0 | ✅ |
| JVM target | 21 | — | 21 | ✅ |

**Дополнительно:** `grep -rnE '\+|\blatest\b|dynamic' android-app/gradle/libs.versions.toml` — пусто.
compileSdk=36 (не 37) — осознанно: AGP 8.13.0 на 37 даёт предупреждение, а предупреждения = ошибки.

**Вердикт: ✅ НЕ ложная.** Все версии точечные, диапазонов нет, расхождений нет.

---

## Гипотеза 4: Сборка не тянет sdkmanager

**Сценарий:**
```
grep -rn 'sdkmanager' android-app/
grep -rn 'sdk\.dir\|android\.sdk' android-app/
ls android-app/local.properties
./gradlew :app:assembleDebug 2>&1 | grep -iE 'sdkmanager|installing|download|platform'
```

**Вывод:**
- `sdkmanager` — **0 упоминаний** в build-файлах.
- `local.properties` — **не существует**.
- В логе сборки нет строк `Download`, `Installing`, `platform`, `build-tools`.
- `ANDROID_HOME` / `ANDROID_SDK_ROOT` — единственный источник пути SDK.

**Вердикт: ✅ НЕ ложная.** Сборка не вызывает sdkmanager. Платформы и build-tools
уже установлены на машине (предусловие P2).

---

## Гипотеза 5: Разрешения в манифесте = ноль, сеть не появилась

**Сценарий:**
```
grep -c 'uses-permission' android-app/app/src/main/AndroidManifest.xml
grep -c 'uses-permission' app/build/intermediates/merged_manifests/debug/.../AndroidManifest.xml
grep -n 'allowBackup' android-app/app/src/main/AndroidManifest.xml
```

**Вывод:**
- **Исходный манифест:** 0 `uses-permission`. Ни `INTERNET`, ни `ACCESS_NETWORK_STATE`,
  ни каких-либо других.
- **Merged-манифест (debug):** 1 permission —
  `ru.titeha.shoppinglist.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` — авто-сгенерированная AGP,
  `protectionLevel="signature"`. Не системное разрешение. Появляется из-за
  `androidx.profileinstaller.ProfileInstallReceiver`.
- `allowBackup="false"` — на месте (строка 5).

**Вердикт: ✅ НЕ ложная.** Сеть не появилась, системных разрешений ноль.
Единственное permission в merged — техническое, AGP-generated, signature-level.

---

## Гипотеза 6: Чистый клон в отдельном GRADLE_USER_HOME собирается

**Сценарий (read-only):** анализ предпосылок без фактического клонирования.

**Проверено:**
- Все необходимые файлы в git: `gradlew`, `gradlew.bat`, `gradle-wrapper.jar`
  (sha256 совпадает с эталоном `e996d45...`), `gradle-wrapper.properties`,
  `libs.versions.toml`, `build.gradle.kts`, `settings.gradle.kts`, все исходники — ✅
- `.gradle/`, `build/`, `.kotlin/` в `.gitignore` — не попадут в клон — ✅
- `local.properties` не существует — не попадёт — ✅
- `git status` — чисто, кроме untracked `.agent/audits/2026-12-10-s1a-review.md`
  (не влияет на сборку)

**Потенциальная проблема (НАЙДЕНА):**
```
Using toolchain 'Eclipse Temurin JDK 21 (21.0.7+6-LTS)' installed via auto-provisioning
without toolchain repositories. This will fail with an error in Gradle 10.
```

`jvmToolchain(21)` в `app/build.gradle.kts` заставляет Gradle auto-provision JDK 21.
Сейчас JDK 21 закэширован в `~/.gradle/jdks/eclipse_adoptium-21-amd64-windows.2`
(204 МБ). В чистом клоне с `GRADLE_USER_HOME=C:\gradle-home-shoppinglist`:

- JDK 21 **не будет** в кэше
- Gradle попытается скачать его, но **без настроенных toolchain repositories**
- На машине без интернета сборка упадёт
- На Gradle 10 это станет **error**, а не warning

**Вердикт: ⚠️ ПОТЕНЦИАЛЬНАЯ ПРОБЛЕМА.** Сейчас собирается благодаря кэшу, но на truly
чистом `GRADLE_USER_HOME` может потребовать настройки toolchain repositories или
явного указания `JAVA_HOME` на JDK ≥21.

---

## Дополнительная находка: баг в MainActivity.kt

**Файл:** `android-app/app/src/main/java/ru/titeha/shoppinglist/MainActivity.kt`, строка 16

```kotlin
setContent {
    ShoppingListScreen(
        versionName = ai.packageName,   // ← packageName = "ru.titeha.shoppinglist"
        isDebug = (ai.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0,
    )
}
```

Передаётся **packageName** вместо **versionName**. На экране отобразится:
- `"Список покупок"` (заголовок)
- `"ShoppingList ru.titeha.shoppinglist (отладочная)"` (подпись)

**Должно быть:** `packageManager.getPackageInfo(packageName, 0).versionName`
или `BuildConfig.VERSION_NAME`.

Тесты `BuildInfoTest` это не ловят — они тестируют функцию `BuildInfo.buildVersionLabel`
напрямую с корректными аргументами. Баг в **вызове**, не в реализации.

---

## Сводный вердикт

| Гипотеза | Вердикт |
|---|---|
| 1. Тесты не запускаются / 0 = success | ✅ Не подтверждена |
| 2. Предупреждения подавлены | ✅ Не подтверждена |
| 3. Версии «поплыли» | ✅ Не подтверждена |
| 4. Сборка тянет sdkmanager | ✅ Не подтверждена |
| 5. Сеть/разрешения в манифесте | ✅ Не подтверждена |
| 6. Чистый клон не соберётся | ⚠️ Потенциальная: JDK 21 toolchain auto-provisioning |

**Зелёный S1-a НЕ является ложным** по первым пяти гипотезам.

Единственная потенциальная уязвимость — toolchain auto-provisioning JDK 21 на чистом
`GRADLE_USER_HOME` — но она не делает текущий результат ложным, а является риском
для будущих сборок на других машинах.

**Дополнительно найден баг:** `MainActivity` передаёт `ai.packageName` вместо
`BuildConfig.VERSION_NAME` — на экране отобразится packageName, а не номер версии.
