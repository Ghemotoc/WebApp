/*
 * Where a long blurb on the story page ends (Sasha, 1 Jan 2027).
 */
package tech.ghemotoc.android.story

import kotlin.test.Test
import kotlin.test.assertEquals
import tech.ghemotoc.ui.story.cutAfterWord

class BlurbCutTest {
    private val blurb = "One week, the walls sing back."

    /** Room for [letters] letters. */
    private fun cut(text: String, letters: Int) = cutAfterWord(text) { it.length <= letters }

    @Test
    fun `a blurb that fits stays whole`() {
        assertEquals(blurb, cut(blurb, letters = 30))
    }

    @Test
    fun `a long blurb ends after a whole word`() {
        assertEquals("One week, the walls…", cut(blurb, letters = 24))
    }

    @Test
    fun `no comma stands before the three dots`() {
        assertEquals("One week…", cut(blurb, letters = 11))
    }

    @Test
    fun `a text without spaces stays as it is, and the page cuts it after three lines`() {
        assertEquals("四十名矿工在地下歌唱", cut("四十名矿工在地下歌唱", letters = 4))
    }
}
