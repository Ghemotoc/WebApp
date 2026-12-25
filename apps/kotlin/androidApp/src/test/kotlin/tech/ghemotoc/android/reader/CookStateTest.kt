/*
 * What the phone remembers of a recipe in use (S1-E16-26).
 */
package tech.ghemotoc.android.reader

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import tech.ghemotoc.ui.platform.DeviceNotes
import tech.ghemotoc.ui.reader.CookState
import tech.ghemotoc.ui.reader.TickList

private const val HOUR = 60 * 60 * 1000L
private const val MINUTE = 60 * 1000L

class CookStateTest {
    /** Notes that last as long as the test. */
    private class NotesInMemory : DeviceNotes {
        val kept = mutableMapOf<String, String>()

        override fun read(name: String): String? = kept[name]

        override fun write(name: String, text: String?) {
            if (text == null) kept.remove(name) else kept[name] = text
        }
    }

    private val notes = NotesInMemory()
    private var now = 5_000_000L

    /** The chapter opened again, as after a new start of the app. */
    private fun opened(chapterId: String = "dumplings") = CookState(chapterId, writtenServes = 4.0, notes) { now }

    @Test
    fun `servings go up and down by one, from 1 to 99`() {
        val cook = opened()
        cook.changeServings(1)
        assertEquals(5.0, cook.servings)
        repeat(9) { cook.changeServings(-1) }
        assertEquals(1.0, cook.servings)
        repeat(120) { cook.changeServings(1) }
        assertEquals(99.0, cook.servings)
    }

    @Test
    fun `ticks stay on the phone, each list and chapter with its own`() {
        opened().tick(TickList.INGREDIENTS, 2, isOn = true)
        now += 30 * 24 * HOUR
        assertTrue(opened().isTicked(TickList.INGREDIENTS, 2))
        assertFalse(opened().isTicked(TickList.TOOLS, 2))
        assertFalse(opened("soup").isTicked(TickList.INGREDIENTS, 2))
    }

    @Test
    fun `a list without ticks leaves nothing behind`() {
        val cook = opened()
        cook.tick(TickList.TOOLS, 0, isOn = true)
        cook.tick(TickList.TOOLS, 0, isOn = false)
        assertTrue(notes.kept.isEmpty())
    }

    @Test
    fun `Cook view opens again on its step for 12 hours`() {
        opened().apply { openCookView(); goToStep(3) }
        now += 11 * HOUR
        assertTrue(opened().isCooking)
        assertEquals(3, opened().step)
        now += 2 * HOUR
        assertFalse(opened().isCooking)
        assertEquals(0, opened().step)
    }

    @Test
    fun `leaving Cook view shows its step on the page and lets the timers run`() {
        val cook = opened()
        cook.openCookView()
        cook.goToStep(4)
        cook.pressTimer(4, minutes = 12)
        cook.closeCookView()
        assertEquals(4, cook.stepToShow)
        assertTrue(cook.hasRunningTimer)
        cook.stepShown()
        assertNull(cook.stepToShow)
    }

    @Test
    fun `the end of a timer is noticed once and never moves the step`() {
        val cook = opened()
        cook.pressTimer(1, minutes = 5)
        now += 4 * MINUTE
        assertFalse(cook.lookAtClock())
        now += 2 * MINUTE
        assertTrue(cook.lookAtClock())
        assertFalse(cook.lookAtClock())
        assertEquals(0, cook.step)
    }

    @Test
    fun `a note that can't be read counts as none`() {
        notes.kept["cook-view:dumplings"] = "not JSON"
        notes.kept["ticks:dumplings:ingredients"] = "{"
        assertEquals(4.0, opened().servings)
        assertFalse(opened().isTicked(TickList.INGREDIENTS, 0))
    }
}
