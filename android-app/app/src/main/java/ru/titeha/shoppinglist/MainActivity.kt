package ru.titeha.shoppinglist

import android.content.pm.ApplicationInfo
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import ru.titeha.shoppinglist.ui.ShoppingListScreen

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
        val ai = applicationInfo
        setContent {
            ShoppingListScreen(
                versionName = BuildConfig.VERSION_NAME,
                isDebug = (ai.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0,
            )
        }
    }
}
