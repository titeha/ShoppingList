package ru.titeha.shoppinglist

/**
 * Формирует подпись версии сборки для отображения на стартовом экране.
 *
 * Чистая функция: без состояния, без Android-зависимостей, тестируется в JVM.
 * Строки-шаблоны резолвятся в Composable из resources и передаются параметрами —
 * чтобы порядок слов и локаль контролировались уровнем отображения (DEV_RULES §4а).
 */
object BuildInfo {
    // Название продукта — не переводится (DEV_RULES §4а).
    private const val BRAND = "ShoppingList"

    fun buildVersionLabel(
        versionName: String,
        isDebug: Boolean,
        debugSuffix: String,
    ): String {
        val base = String.format("%s %s", BRAND, versionName)
        return if (isDebug) "$base$debugSuffix" else base
    }
}
