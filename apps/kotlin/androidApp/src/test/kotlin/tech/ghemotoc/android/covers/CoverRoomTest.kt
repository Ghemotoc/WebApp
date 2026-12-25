/* The room a title gets on a cover, and covers from margin to margin (S1-E16-17a). */
package tech.ghemotoc.android.covers

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue
import tech.ghemotoc.ui.covers.LABEL_ROOMS
import tech.ghemotoc.ui.covers.LabelRoom
import tech.ghemotoc.ui.covers.TitlePlace
import tech.ghemotoc.ui.covers.titlePlaceFor
import tech.ghemotoc.ui.stories.coversInLine

class CoverRoomTest {
    /** The place of a title whose longest word is [longestWord] wide at full size. */
    private fun placeOf(longestWord: Double) = titlePlaceFor(LABEL_ROOMS) { step, room -> longestWord * step <= room.words }

    @Test
    fun `a title that fits keeps its size and the website's label`() {
        assertEquals(TitlePlace(1.0, LabelRoom(width = 80.8, edge = 4.0)), placeOf(60.0))
    }

    @Test
    fun `a longer word takes the label's margins first, then a wider label, at the same size`() {
        assertEquals(TitlePlace(1.0, LabelRoom(width = 80.8, edge = 1.0)), placeOf(75.0))
        assertEquals(TitlePlace(1.0, LabelRoom(width = 97.0, edge = 1.0)), placeOf(90.0))
    }

    @Test
    fun `a word wider than the cover gets smaller until it fits, and never breaks`() {
        val place = placeOf(140.0)
        assertTrue(place.step < 1.0)
        assertTrue(140.0 * place.step <= place.room.words)
    }

    @Test
    fun `a title too tall for the label gets a wider one, then a smaller size`() {
        assertEquals(97.0, titlePlaceFor(LABEL_ROOMS) { _, room -> room.words > 90 }.room.width)
        assertTrue(titlePlaceFor(LABEL_ROOMS) { step, _ -> step < 0.7 }.step < 0.7)
        assertEquals(0.3, titlePlaceFor(LABEL_ROOMS) { _, _ -> false }.step)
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
