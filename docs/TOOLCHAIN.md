# Цепочка инструментов

Сборка и тесты выполняются из копии `android-app/` (не из репозитория). Все вызовы Gradle —
`--no-daemon --console=plain`, чтобы результат был детерминированным и без кэша daемона.

## Версии (зафиксированы)

| Компонент | Версия | Источник |
|---|---|---|
| Gradle | 9.3.1 | `gradle/wrapper/gradle-wrapper.properties` |
| Kotlin (плагины) | 2.2.20 | `gradle/libs.versions.toml` (`kotlin`, `compose-compiler`) |
| Kotlin (встроенный, для скриптов Gradle) | 2.2.21 | Gradle 9.3.1 |
| Android Gradle Plugin (AGP) | 8.13.0 | `gradle/libs.versions.toml` (`agp`) |
| Compose compiler | 2.2.20 | через `org.jetbrains.kotlin.plugin.compose` |
| Compose BOM | 2025.09.01 | `gradle/libs.versions.toml` (`composeBom`) |
| KSP (Kotlin Symbol Processing) | 2.2.20-2.0.2 | `gradle/libs.versions.toml` (`ksp`) |

### Версии runtime (привязаны к Compose BOM)

- `androidx.compose.material3` → 1.4.0
- `androidx.compose.ui` → версия из BOM
- `androidx.compose.ui.tooling.preview` → версия из BOM
- `androidx.core:core-ktx` → 1.17.0
- `androidx.activity:activity-compose` → 1.11.0
- `junit:junit` (тесты) → 4.13.2

> BOM задаёт согласованную версию всей Compose-библиотеки. Если BOM обновится, версии runtime
> подтянутся сами — менять их вручную не нужно (и не следует).

## JDK / Android SDK

- JDK: Android Studio **jbr**, версия **25.0.3**. Переменная `JAVA_HOME`.
  Kotlin-цель `jvmTarget = 21`; AGP требует JDK 21+, поэтому jbr 25.0.3 подходит.
- Android SDK (`ANDROID_HOME`):
  - Platforms: `android-36` (compile/targetSdk 36, minSdk 26), дополнительно `android-37.0`.
  - Build-tools: `35.0.0`, `36.0.0`, `37.0.0`.

## Обязательные переменные окружения

```
export JAVA_HOME="C:\Program Files\Android\Android Studio\jbr"
export ANDROID_HOME="C:\Android\Sdk"
export GRADLE_USER_HOME="%USERPROFILE%\.gradle"
```

`ANDROID_HOME`/`LOCALAPPDATA` — для `sdkmanager` (установка platform/build-tools). `GRADLE_USER_HOME`
изолирует кэш проекта.

## Команды

```bash
# Сборка debug (0 предупреждений — allWarningsAsErrors=true)
./gradlew :app:assembleDebug --no-daemon --console=plain

# Юнит-тесты (Kotlin, без Android-фреймворка)
./gradlew :app:testDebugUnitTest --no-daemon --console=plain

# Полная чистая сборка из копии (проверка отсутствия предупреждений)
./gradlew clean :app:assembleDebug :app:testDebugUnitTest --no-daemon --console=plain

# Версии инструментов
./gradlew --version

# Управляющие задачи модуля (перечислить)
./gradlew :app:tasks --all --console=plain
```

Работать нужно из `android-app/`, источники кода — `app/src/main/...` (не `android-app/app/...`).

## Проверка окружения

```bash
cd android-app
./gradlew --version                 # Gradle 9.3.1, Kotlin 2.2.21
ls "$ANDROID_HOME/platforms"        # android-36
ls "$ANDROID_HOME/build-tools"      # 35.0.0 36.0.0 37.0.0
```
