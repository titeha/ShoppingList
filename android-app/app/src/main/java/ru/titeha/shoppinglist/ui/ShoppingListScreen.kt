package ru.titeha.shoppinglist.ui

import androidx.compose.foundation.layout.*
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import ru.titeha.shoppinglist.BuildInfo

/**
 * Стартовый экран: заголовок из strings.xml и подпись версии сборки.
 * Версия и режим (debug/release) приходят из Activity — без BuildConfig.
 */
@Composable
fun ShoppingListScreen(versionName: String, isDebug: Boolean) {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(24.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Text(
            text = "app_name",
            style = MaterialTheme.typography.headlineLarge,
            textAlign = TextAlign.Center,
            modifier = Modifier.fillMaxWidth(),
        )
        Text(
            text = BuildInfo.buildVersionLabel(versionName, isDebug = isDebug),
            style = MaterialTheme.typography.bodyLarge,
            textAlign = TextAlign.Center,
            modifier = Modifier.fillMaxWidth(),
        )
    }
}
