/*
 * Tests where a phone's bar puts its title (S1-E16-19).
 * Who calls it: the Android unit tests.
 */
package tech.ghemotoc.android.components

import tech.ghemotoc.ui.components.centeredTitleStart
import kotlin.test.Test
import kotlin.test.assertEquals

class CenteredBarTest {
    @Test
    fun `a short title stands in the middle of the screen whatever is beside it`() {
        assertEquals(150, centeredTitleStart(bar = 400, start = 48, end = 96, title = 100))
    }

    @Test
    fun `a title that would touch a button is centered between the buttons`() {
        assertEquals(58, centeredTitleStart(bar = 400, start = 48, end = 96, title = 236))
    }

    @Test
    fun `a title as wide as the room fills it exactly`() {
        assertEquals(48, centeredTitleStart(bar = 400, start = 48, end = 96, title = 256))
    }
}
