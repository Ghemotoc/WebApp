/*
 * The words under a phone's tabs come with a pull past the end of the page (S1-E16-60).
 */
package tech.ghemotoc.android.navigation

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.input.nestedscroll.NestedScrollSource
import androidx.compose.ui.unit.Velocity
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlinx.coroutines.runBlocking
import tech.ghemotoc.ui.navigation.TabWords

private const val FAR_ENOUGH = 48f

class TabWordsTest {
    private val words = TabWords()
    private val page = words.listener(FAR_ENOUGH)

    /** The finger goes up by [pixels] on a page that is at its end. */
    private fun pullPastEnd(pixels: Float, source: NestedScrollSource = NestedScrollSource.UserInput) {
        page.onPreScroll(Offset(0f, -pixels), source)
        page.onPostScroll(Offset.Zero, Offset(0f, -pixels), source)
    }

    @Test
    fun `scrolling down a long page shows no words`() {
        page.onPostScroll(consumed = Offset(0f, -500f), available = Offset.Zero, source = NestedScrollSource.UserInput)
        assertFalse(words.areShown)
        assertEquals(0f, words.pulled)
    }

    @Test
    fun `a pull past the end brings the words`() {
        pullPastEnd(24f)
        assertEquals(0.5f, words.pulled)
        pullPastEnd(24f)
        assertTrue(words.areShown)
    }

    @Test
    fun `a page that rolls on to its end by itself shows no words`() {
        pullPastEnd(500f, NestedScrollSource.SideEffect)
        assertFalse(words.areShown)
    }

    @Test
    fun `two short pulls don't add up`() {
        pullPastEnd(30f)
        runBlocking { page.onPreFling(Velocity.Zero) }
        pullPastEnd(30f)
        assertFalse(words.areShown)
    }

    @Test
    fun `the words stay when the finger lets go and leave when the page scrolls up`() {
        pullPastEnd(60f)
        runBlocking { page.onPreFling(Velocity.Zero) }
        assertTrue(words.areShown)
        page.onPreScroll(Offset(0f, 5f), NestedScrollSource.UserInput)
        assertFalse(words.areShown)
        assertEquals(0f, words.pulled)
    }

    @Test
    fun `another tab starts with icons`() {
        pullPastEnd(60f)
        words.hide()
        assertFalse(words.areShown)
    }
}
