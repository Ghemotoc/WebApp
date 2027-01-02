/* Which words are selected, whatever stands between them on the screen, and where the bar goes (S1-E16-36). */
package tech.ghemotoc.android.passage

import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import tech.ghemotoc.ui.notes.ChosenWords
import tech.ghemotoc.ui.passage.BarRoom
import tech.ghemotoc.ui.passage.ShownText
import tech.ghemotoc.ui.passage.WordSpan
import tech.ghemotoc.ui.passage.barPlace
import tech.ghemotoc.ui.passage.isOnNotedWords
import tech.ghemotoc.ui.passage.startsIn
import tech.ghemotoc.ui.passage.wordsAt

class PassageWordsTest {
    /** "The lamp" with the footnote's number 1 after it, then " burned". */
    private val withMark = ShownText("The lamp\u20091\u2009 burned", listOf(WordSpan(8, 11)))

    @Test
    fun `a footnote's number is no part of the words`() {
        assertEquals("The lamp burned", withMark.words)
        assertEquals(4, withMark.toWords(4))
        assertEquals(8, withMark.toWords(9), "in the middle of the number")
        assertEquals(9, withMark.toWords(12))
    }

    @Test
    fun `a character is found again on the screen, before and after a footnote`() {
        assertEquals(7, withMark.toShown(7))
        assertEquals(12, withMark.toShown(9))
        assertEquals("b", withMark.text[withMark.toShown("The lamp b".length - 1)].toString())
    }

    @Test
    fun `two lines of a poem that say the same are told apart`() {
        val lines = listOf("Rain.", "", "Rain.", "Only rain.").map { ShownText(it) }
        assertEquals(listOf<Int?>(0, 5, 8, 14), startsIn("Rain.\n\n Rain.\nOnly rain.", lines))
    }

    @Test
    fun `a name the page adds is no part of the text`() =
        assertEquals(listOf<Int?>(null, 0), startsIn("Who is there?", listOf("BERNARDO", "Who is there?").map { ShownText(it) }))

    @Test
    fun `a poem's words keep their lines without the indents`() {
        assertEquals(ChosenWords("late.\na small", 12, 27), wordsAt("The tram is late.\n  a small umbrella.", WordSpan(12, 27)))
        assertEquals("lamp room", wordsAt("The lamp room.", WordSpan(4, 13)).text)
    }

    @Test
    fun `a tap knows whether it is on underlined words`() {
        val words = listOf("lamp room")
        assertTrue(isOnNotedWords("The lamp room.", words, 5))
        assertFalse(isOnNotedWords("The lamp room.", words, 1))
        assertFalse(isOnNotedWords("The lamp room.", words, 13))
        assertFalse(isOnNotedWords("The lamp room.", listOf("an earlier version"), 5))
    }

    @Test
    fun `selected words grow in either direction`() {
        assertEquals(WordSpan(4, 13), WordSpan(4, 8).joinedWith(WordSpan(9, 13)))
        assertEquals(WordSpan(0, 8), WordSpan(4, 8).joinedWith(WordSpan(0, 3)))
    }

    private val room = BarRoom(width = 400, top = 60, bottom = 800, gap = 8)
    private val bar = IntSize(200, 48)

    @Test
    fun `the bar stands over the words`() =
        assertEquals(IntOffset(100, 244), barPlace(bar, Rect(150f, 300f, 250f, 330f), room, under = 16))

    @Test
    fun `without room above, the bar stands under the words and their dots`() =
        assertEquals(IntOffset(100, 124), barPlace(bar, Rect(150f, 70f, 250f, 100f), room, under = 16))

    @Test
    fun `the bar stays on the page`() {
        assertEquals(8, barPlace(bar, Rect(0f, 300f, 20f, 330f), room, under = 16).x)
        assertEquals(192, barPlace(bar, Rect(380f, 300f, 400f, 330f), room, under = 16).x)
        // A paragraph taller than the page: the bar stands over its last lines.
        assertEquals(752, barPlace(bar, Rect(0f, -50f, 400f, 900f), room, under = 16).y)
    }

    @Test
    fun `a card on a phone stands in the middle of the page`() {
        val card = IntSize(360, 200)
        val atTheEdge = Rect(0f, 300f, 60f, 330f)
        val phone = BarRoom(width = 400, top = 60, bottom = 800, gap = 8, centersWide = true)
        assertEquals(20, barPlace(card, atTheEdge, phone, under = 16).x)
        // On a tablet it stays at the word.
        val tablet = BarRoom(width = 1200, top = 60, bottom = 800, gap = 8, centersWide = true)
        assertEquals(8, barPlace(card, atTheEdge, tablet, under = 16).x)
    }
}
