package ru.titeha.shoppinglist

import org.junit.Assert.assertEquals
import org.junit.Test

class BuildInfoTest {
    private val debugSuffix = " (debug)"

    @Test
    fun debugTagIsAppended() {
        assertEquals(
            "ShoppingList 1.0.0 (debug)",
            BuildInfo.buildVersionLabel("1.0.0", isDebug = true, debugSuffix = debugSuffix),
        )
    }

    @Test
    fun releaseHasNoTag() {
        assertEquals(
            "ShoppingList 1.0.0",
            BuildInfo.buildVersionLabel("1.0.0", isDebug = false, debugSuffix = debugSuffix),
        )
    }
}
