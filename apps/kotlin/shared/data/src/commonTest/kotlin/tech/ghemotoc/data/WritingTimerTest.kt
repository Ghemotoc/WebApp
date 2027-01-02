/*
 * The writing timer's rules (S1-E16-82); the website's timerClock.test.ts checks the same ones.
 */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.serialization.json.Json

private const val MINUTE = 60_000L

class WritingTimerTest {
    private var now = 1_000_000L
    private val timer = WritingTimer { now }
    private val page get() = timer.page.value

    @Test
    fun `a countdown starts with its whole time and a stopwatch at nothing`() {
        timer.start(TimerSettings(minutes = 25))
        assertEquals(1500, timer.secondsShown())
        timer.start(TimerSettings(minutes = null))
        assertEquals(0, timer.secondsShown())
        now += 90_500
        assertEquals(90, timer.secondsShown())
    }

    @Test
    fun `a pause does not count`() {
        timer.start(TimerSettings(minutes = 25))
        now += 5 * MINUTE
        timer.pause()
        now += 60 * MINUTE
        assertEquals(1200, timer.secondsShown())
        timer.goOn()
        now += MINUTE
        assertEquals(1140, timer.secondsShown())
    }

    @Test
    fun `a countdown that ends sounds once and only when the writer asked for it`() {
        timer.start(TimerSettings(minutes = 25, hasSound = true))
        assertFalse(timer.lookAtClock())
        now += 25 * MINUTE
        assertTrue(timer.lookAtClock())
        assertFalse(timer.lookAtClock())
        timer.start(TimerSettings(minutes = 25))
        now += 25 * MINUTE
        assertFalse(timer.lookAtClock())
        assertEquals(TimerStatus.ENDED, page.clock?.status)
    }

    @Test
    fun `a countdown is right after the phone slept and stays silent then`() {
        timer.start(TimerSettings(minutes = 25, hasSound = true))
        now += 300 * MINUTE
        assertFalse(timer.lookAtClock())
        assertEquals(TimerStatus.ENDED, page.clock?.status)
        assertEquals(25, page.clock?.minutesRun)
        assertTrue(page.clock?.ranOut == true)
    }

    @Test
    fun `stop keeps the result until the writer closes it`() {
        timer.start(TimerSettings(minutes = null))
        now += 3 * MINUTE + 59_000
        timer.stop()
        now += 9 * MINUTE
        assertEquals(3, page.clock?.minutesRun)
        assertEquals(false, page.clock?.ranOut)
        timer.goOn()
        assertEquals(TimerStatus.ENDED, page.clock?.status)
        timer.close()
        assertNull(page.clock)
    }

    @Test
    fun `a clock that is set back never shows more than the whole time`() {
        timer.start(TimerSettings(minutes = 25))
        now -= 10 * MINUTE
        assertEquals(1500, timer.secondsShown())
    }

    @Test
    fun `the words of every chapter since the start add up and never go under nothing`() {
        timer.noteWords("before", 9)
        timer.start(TimerSettings(minutes = 25, wordTarget = 500))
        assertEquals(0, page.words)
        timer.noteWords("one", 100)
        timer.noteWords("one", 130)
        timer.noteWords("two", 40)
        timer.noteWords("two", 45)
        assertEquals(35, page.words)
        timer.noteWords("one", 10)
        assertEquals(0, page.words)
    }

    @Test
    fun `another story ends the timer and another chapter does not`() {
        timer.openStory("lift")
        timer.start(TimerSettings(minutes = 25))
        timer.openStory("lift")
        assertTrue(page.isCounting)
        timer.openStory("salt")
        assertNull(page.clock)
    }

    @Test
    fun `words written after the end do not count`() {
        timer.start(TimerSettings(minutes = 1))
        timer.noteWords("one", 10)
        timer.noteWords("one", 30)
        timer.stop()
        timer.noteWords("one", 90)
        assertEquals(20, page.words)
    }

    @Test
    fun `in a recipe only the words that were typed count`() {
        val fields = Json.parseToJsonElement(
            """{"intro":"From grandmother","serves":4,"difficulty":"easy","diet":["vegan"],
                "ingredients":[{"quantity":"2","unit":"cups","name":"red beans"}],"steps":[{"text":"Stir it.","picture":"7d0f"}]}""",
        )
        assertEquals("From grandmother\n2\nred beans\nStir it.", writtenInFields(fields))
    }

    @Test
    fun `the fields take whole numbers only`() {
        assertEquals(listOf(1, 180, 25), listOf("1", "180", " 25 ").map(::readTimerMinutes))
        listOf("", "0", "181", "2.5", "-3", "ten", "99999999999").forEach { assertNull(readTimerMinutes(it), it) }
        assertTrue(isWordTarget(""))
        assertNull(readWordTarget(""))
        assertEquals(500, readWordTarget("500"))
        listOf("0", "-1", "many").forEach { assertFalse(isWordTarget(it), it) }
    }
}
