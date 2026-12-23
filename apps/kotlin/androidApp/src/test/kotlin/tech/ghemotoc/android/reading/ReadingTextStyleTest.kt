/*
 * Tests the size, column and font of chapter text (APPS-RS-1).
 * Who calls it: the Android unit tests. The sums are tested with the website's cases in :shared:core.
 */
package tech.ghemotoc.android.reading

import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import tech.ghemotoc.core.database.ReadingFont
import tech.ghemotoc.core.database.ReadingLineWidth
import tech.ghemotoc.data.ReadingSettings
import tech.ghemotoc.ui.reading.readingColumn
import tech.ghemotoc.ui.reading.readingFontFamily
import tech.ghemotoc.ui.reading.readingTextSize
import tech.ghemotoc.ui.theme.GhemotocFonts
import kotlin.test.Test
import kotlin.test.assertEquals

class ReadingTextStyleTest {
    private val phone = 390.dp

    @Test
    fun `a picked size ignores the device's own text size`() {
        assertEquals(20, readingTextSize(ReadingSettings(textSize = 20), fontScale = 2f, windowWidth = phone))
    }

    @Test
    fun `with no size picked the text grows with the device, up to the largest size`() {
        assertEquals(17, readingTextSize(ReadingSettings(), fontScale = 1f, windowWidth = phone))
        assertEquals(26, readingTextSize(ReadingSettings(), fontScale = 1.5f, windowWidth = phone))
        assertEquals(28, readingTextSize(ReadingSettings(), fontScale = 2f, windowWidth = phone))
        assertEquals(20, readingTextSize(ReadingSettings(), fontScale = 1f, windowWidth = 840.dp))
    }

    @Test
    fun `the column is as wide as the picked line width`() {
        assertEquals(560.dp, readingColumn(ReadingSettings(lineWidth = ReadingLineWidth.NARROW)))
        assertEquals(680.dp, readingColumn(ReadingSettings()))
    }

    @Test
    fun `each font choice has its own family`() {
        val fonts = GhemotocFonts(
            heading = FontFamily.Default,
            body = FontFamily.SansSerif,
            story = FontFamily.Serif,
            display = FontFamily.Default,
            handwriting = FontFamily.Default,
            dyslexia = FontFamily.Cursive,
            hyperlegible = FontFamily.Monospace,
        )
        assertEquals(FontFamily.SansSerif, readingFontFamily(ReadingFont.SANS, fonts))
        assertEquals(FontFamily.Serif, readingFontFamily(ReadingFont.SERIF, fonts))
        assertEquals(FontFamily.Cursive, readingFontFamily(ReadingFont.DYSLEXIA_FRIENDLY, fonts))
        assertEquals(FontFamily.Monospace, readingFontFamily(ReadingFont.ATKINSON_HYPERLEGIBLE, fonts))
    }
}
