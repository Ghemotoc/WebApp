/* The room a title gets on a cover, and covers from margin to margin (S1-E16-17a). */
package tech.ghemotoc.android.covers

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue
import tech.ghemotoc.ui.covers.labelRoomFor
import tech.ghemotoc.ui.stories.coversInLine

class CoverRoomTest {
    @Test
    fun `a title that fits keeps the website's label`() {
        assertEquals(4.0, labelRoomFor(60.0) { true }.edge)
    }

    @Test
    fun `a longer word takes the label's margins first, then a wider label`() {
        val withoutMargins = labelRoomFor(75.0) { true }
        val widened = labelRoomFor(90.0) { true }
        assertEquals(80.8, withoutMargins.width)
        assertEquals(1.0, withoutMargins.edge)
        assertTrue(widened.width > withoutMargins.width)
    }

    @Test
    fun `a word wider than the cover gets the widest label and breaks there`() {
        assertEquals(labelRoomFor(90.0) { true }, labelRoomFor(140.0) { true })
    }

    @Test
    fun `a title too tall for the label gets a wider one`() {
        assertEquals(97.0, labelRoomFor(40.0) { it.words > 90 }.width)
    }

    @Test
    fun `a phone has three covers in a line, smaller only when it is narrow`() {
        assertEquals(listOf(96, 96, 96), coversInLine(room = 328, cover = 96, gap = 12))
        assertEquals(listOf(88, 88, 88), coversInLine(room = 288, cover = 96, gap = 12))
    }

    @Test
    fun `a wider window has more covers of the same size`() {
        assertEquals(List(6) { 96 }, coversInLine(room = 700, cover = 96, gap = 12))
    }
}
