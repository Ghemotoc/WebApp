/*
 * Tests the size, column and font of chapter text (APPS-RS-1).
 * Who calls it: the Android unit tests. The sums are tested with the website's cases in :shared:core.
 */
package tech.ghemotoc.android.reading

import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import kotlin.test.Test
import kotlin.test.assertEquals
import tech.ghemotoc.core.database.ReadingFont
import tech.ghemotoc.core.database.ReadingLineWidth
import tech.ghemotoc.data.ReadingSettings
import tech.ghemotoc.ui.reading.readingColumn
import tech.ghemotoc.ui.reading.readingFontFamily
import tech.ghemotoc.ui.reading.readingTextSize
import tech.ghemotoc.ui.theme.GhemotocFonts

class ReadingTextStyleTest {
    private val phone = DpSize(390.dp, 844.dp)

    @Test
    fun `a picked size ignores the device's own text size`() {
        assertEquals(20, readingTextSize(ReadingSettings(textSize = 20), fontScale = 2f, window = phone))
    }

    @Test
    fun `with no size picked the text grows with the phone, without a limit`() {
        assertEquals(18, readingTextSize(ReadingSettings(), fontScale = 1f, window = phone))
        assertEquals(27, readingTextSize(ReadingSettings(), fontScale = 1.5f, window = phone))
        assertEquals(36, readingTextSize(ReadingSettings(), fontScale = 2f, window = phone))
        assertEquals(56, readingTextSize(ReadingSettings(), fontScale = 3.1f, window = phone))
        assertEquals(20, readingTextSize(ReadingSettings(), fontScale = 1f, window = DpSize(840.dp, 1100.dp)))
    }

    @Test
    fun `text on a small setting stays readable`() {
        assertEquals(14, readingTextSize(ReadingSettings(), fontScale = 0.5f, window = phone))
    }

    @Test
    fun `a phone held sideways keeps the phone's text size`() {
        assertEquals(18, readingTextSize(ReadingSettings(), fontScale = 1f, window = DpSize(844.dp, 390.dp)))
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
