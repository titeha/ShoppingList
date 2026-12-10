package ru.titeha.shoppinglist

/**
 * Формирует подпись версии сборки для отображения на стартовом экране.
 * Чистая функция: без состояния, без Android-зависимостей, тестируется в JVM.
 */
object BuildInfo {
    fun buildVersionLabel(versionName: String, isDebug: Boolean): String {
        val base = "ShoppingList $versionName"
        return if (isDebug) "$base (debug)" else base
    }
}
