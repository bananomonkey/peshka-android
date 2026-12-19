package io.checkersai.checkers_ai

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class NativeStringsTest {

    @Test
    fun formatReplacesOneBasedPlaceholders() {
        // Floating-panel templates use {1}, {2}, ...; formatting must never
        // leave literal braces in the panel (the old off-by-one bug).
        assertEquals(
            "Сторона: авто (белые)",
            NativeStrings.format("panelSideAuto", "белые")
        )
        assertEquals(
            "Сторона: чёрные",
            NativeStrings.format("panelSide", "чёрные")
        )
        assertEquals(
            "Глубина: 12 · 830 мс",
            NativeStrings.format("depthLabel", 12, 830)
        )
        assertEquals(
            "Оценка: +0.25",
            NativeStrings.format("evalLabel", "+0.25")
        )
        assertEquals("Перезапустить распознавание", NativeStrings.get("cdRestart"))
        assertFalse(NativeStrings.format("depthLabel", 12, 830).contains("{"))
        assertFalse(NativeStrings.format("depthLabel", 12, 830).contains("}"))
    }

    @Test
    @Suppress("UNCHECKED_CAST")
    fun everyNativeStringSupportsAllEightLanguages() {
        val field = NativeStrings::class.java.getDeclaredField("table")
        field.isAccessible = true
        val table = field.get(NativeStrings) as Map<String, Map<String, String>>
        val languages = listOf("ru", "en", "es", "pt", "fr", "de", "tr", "zh")
        assertTrue(table.isNotEmpty())
        for ((key, row) in table) {
            for (lang in languages) {
                val value = row[lang]
                assertTrue("$key missing $lang", !value.isNullOrBlank())
            }
        }
        assertEquals("重新开始识别", table["cdRestart"]?.get("zh"))
    }
}
