/*
 * Tests how wide a page's buttons are and when two of them share a line (S1-E16-17b,
 * S1-E16-32).
 * Who calls it: the Android unit tests.
 */
package tech.ghemotoc.android.components

import tech.ghemotoc.ui.components.ButtonPlan
import tech.ghemotoc.ui.components.LineSharing
import tech.ghemotoc.ui.components.buttonPlan
import kotlin.test.Test
import kotlin.test.assertEquals

class ButtonPlanTest {
    /** The plan on a page [room] wide, with the app's own 300 and 12. */
    private fun plan(vararg words: Int, room: Int = 358, sharing: LineSharing = LineSharing.TWO): ButtonPlan =
        buttonPlan(words.toList(), room, usualWidth = 300, gap = 12, sharing = sharing)

    @Test
    fun `one button is 300 wide`() {
        assertEquals(ButtonPlan(width = 300, lineWidth = 300, onFirstLine = 1), plan(90))
    }

    @Test
    fun `one button is as wide as a narrow phone's page`() {
        assertEquals(ButtonPlan(width = 288, lineWidth = 288, onFirstLine = 1), plan(90, room = 288))
    }

    @Test
    fun `two short buttons share the line with the same width`() {
        assertEquals(ButtonPlan(width = 173, lineWidth = 358, onFirstLine = 2), plan(90, 173))
    }

    @Test
    fun `two buttons stand under each other when one doesn't fit in its half`() {
        assertEquals(ButtonPlan(width = 300, lineWidth = 300, onFirstLine = 1), plan(90, 174))
    }

    @Test
    fun `two buttons never grow wider than 300 each on a tablet`() {
        assertEquals(ButtonPlan(width = 300, lineWidth = 612, onFirstLine = 2), plan(90, 90, room = 720))
    }

    @Test
    fun `long words make a button wider, but never wider than the page`() {
        assertEquals(330, plan(330).width)
        assertEquals(358, plan(500).width)
    }

    @Test
    fun `buttons that must stay under each other do so where they would fit`() {
        assertEquals(1, plan(90, 90, sharing = LineSharing.NEVER).onFirstLine)
    }

    @Test
    fun `a group whose buttons are all left out takes no room`() {
        assertEquals(1, plan().onFirstLine)
    }

    @Test
    fun `Download stands under Start reading and Add to shelf, as wide as their line`() {
        assertEquals(ButtonPlan(width = 173, lineWidth = 358, onFirstLine = 2), plan(100, 120, 130, sharing = LineSharing.FIRST_TWO))
    }

    @Test
    fun `Download shares the line with Start reading when there is no shelf button`() {
        assertEquals(ButtonPlan(width = 173, lineWidth = 358, onFirstLine = 2), plan(100, 130, sharing = LineSharing.FIRST_TWO))
    }

    @Test
    fun `three buttons beside a cover share one line, and only two where the third has no room`() {
        assertEquals(ButtonPlan(width = 180, lineWidth = 564, onFirstLine = 3), plan(100, 120, 130, room = 564, sharing = LineSharing.ALL))
        assertEquals(ButtonPlan(width = 194, lineWidth = 400, onFirstLine = 2), plan(100, 120, 130, room = 400, sharing = LineSharing.ALL))
    }

    @Test
    fun `three buttons with long words each have a line of their own`() {
        assertEquals(ButtonPlan(width = 300, lineWidth = 300, onFirstLine = 1), plan(100, 210, 130, sharing = LineSharing.FIRST_TWO))
    }

    @Test
    fun `three buttons in any other group stay under each other`() {
        assertEquals(1, plan(90, 90, 90).onFirstLine)
    }
}
