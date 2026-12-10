# Зависимости

Фиксация внешних зависимостей перед добавлением в манифест (см. `docs/DEV_RULES.md` §3).
Все зависимости здесь — официальные артефакты Google/Android Open Source Project из Maven
Repository (Google), с открытым исходным кодом. Проверены на момент создания скелета (S1-a).

## Runtime

| Зависимость | Версия | Где | Зачем | Вердикт |
|---|---|---|---|---|
| `androidx.activity:activity-compose` | 1.11.0 | `activityCompose` | `ComponentActivity`, `setContent`, `enableEdgeToEdge` | Официально, Google, AOSP |
| `androidx.compose.material3` | 1.4.0 | через BOM | Material3-компоненты (Text, Column, тема) | Официально, Google, AOSP |
| `androidx.compose.ui` | из BOM | через BOM | базовые UI-примитивы, dp/sp | Официально, Google, AOSP |
| `androidx.compose.ui.tooling.preview` | из BOM | явная | аннотация `@Preview` | Официально, Google, AOSP |
| `androidx.core:core-ktx` | 1.17.0 | через BOM | Kotlin-расширения Android | Официально, Google, AOSP |

Versioning: runtime-версии управляются **Compose BOM 2025.09.01**. Их не указывают прямо —
меняет BOM.

## Тесты

| Зависимость | Версия | Зачем | Вердикт |
|---|---|---|---|
| `junit:junit` | 4.13.2 | JUnit4 для юнит-тестов (`BuildInfoTest`) | Официально, Apache 2.0 |

## Плагины (Gradle)

| Плагин | Версия | Зачем | Вердикт |
|---|---|---|---|
| `com.android.application` (AGP) | 8.13.0 | Android Gradle Plugin | Официально, Google |
| `org.jetbrains.kotlin.android` | 2.2.20 | Kotlin/Android | Официально, JetBrains |
| `org.jetbrains.kotlin.plugin.compose` | 2.2.20 | Compose compiler | Официально, JetBrains |
| `com.google.devtools.ksp` | 2.2.20-2.0.2 | KSP (приложен, но без processora в скелете) | Официально, Google DevTools |

## Когда проверяли

- Дата проверки: начало S1-a (создание скелета).
- Метод: все пять артефактов — официальные, из публичного репозитория Google/Maven, открытый
  исходный код, активные maintainer'ы (Google/Android Team, JetBrains). Транзитивных
  сторонних библиотек нет — только Google/AndroidX + JUnit.

## Что НЕ добавлялось (намеренно, по карточке и DEV_RULES)

- Room, serialization, DI-framework, navigation, network — запрещены на этом этапе.
- KSP приложен, но **без процессора** — в скелете не нужен; процессор подключается позже
  через `ksp(libs.androidx.room.compiler)` (см. карточку M0-S1).

## Обновление

При обновлении BOM/версий читать changelog перед апгрейдом (DEV_RULES.md §3 п.6).
Добавлять новую зависимость — только с записью в этом файле.
