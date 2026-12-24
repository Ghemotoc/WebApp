/*
 * Tests how wide a page's buttons are and when two of them share a line (S1-E16-17b).
 * Who calls it: the Android unit tests.
 */
package tech.ghemotoc.android.components

import tech.ghemotoc.ui.components.ButtonPlan
import tech.ghemotoc.ui.components.buttonPlan
import kotlin.test.Test
import kotlin.test.assertEquals

class ButtonPlanTest {
    /** The plan on a page [room] wide, with the app's own 300 and 12. */
    private fun plan(vararg words: Int, room: Int = 358, isStacked: Boolean = false): ButtonPlan =
        buttonPlan(words.toList(), room, usualWidth = 300, gap = 12, isStacked = isStacked)

    @Test
    fun `one button is 300 wide`() {
        assertEquals(ButtonPlan(width = 300, lineWidth = 300, isSideBySide = false), plan(90))
    }

    @Test
    fun `one button is as wide as a narrow phone's page`() {
        assertEquals(ButtonPlan(width = 288, lineWidth = 288, isSideBySide = false), plan(90, room = 288))
    }

    @Test
    fun `two short buttons share the line with the same width`() {
        assertEquals(ButtonPlan(width = 173, lineWidth = 358, isSideBySide = true), plan(90, 173))
    }

    @Test
    fun `two buttons stand under each other when one doesn't fit in its half`() {
        assertEquals(ButtonPlan(width = 300, lineWidth = 300, isSideBySide = false), plan(90, 174))
    }

    @Test
    fun `two buttons never grow wider than 300 each on a tablet`() {
        assertEquals(ButtonPlan(width = 300, lineWidth = 612, isSideBySide = true), plan(90, 90, room = 720))
    }

    @Test
    fun `long words make a button wider, but never wider than the page`() {
        assertEquals(330, plan(330).width)
        assertEquals(358, plan(500).width)
    }

    @Test
    fun `buttons that must stay under each other do so where they would fit`() {
        assertEquals(false, plan(90, 90, isStacked = true).isSideBySide)
    }

    @Test
    fun `a group whose buttons are all left out takes no room`() {
        assertEquals(false, plan().isSideBySide)
    }
}
