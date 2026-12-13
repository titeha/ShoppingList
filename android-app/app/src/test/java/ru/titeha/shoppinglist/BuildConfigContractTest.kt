package ru.titeha.shoppinglist

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Test

/**
 * Контракт BuildConfig: экран получает настоящий номер версии, а не имя пакета.
 *
 * Защита от дефекта, когда в качестве `versionName` передаётся `ai.packageName`
 * (на экран показывался `ru.titeha.shoppinglist` вместо `1.0.0`).
 */
class BuildConfigContractTest {

    @Test
    fun versionNameIsRealVersion() {
        assertEquals("1.0.0", BuildConfig.VERSION_NAME)
    }

    @Test
    fun versionNameIsNotPackageName() {
        // Имя пакета не может быть номером версии — ровно этот дефект и ловится.
        assertNotEquals(BuildConfig.APPLICATION_ID, BuildConfig.VERSION_NAME)
    }
}
