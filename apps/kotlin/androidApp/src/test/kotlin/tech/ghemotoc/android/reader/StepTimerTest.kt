/*
 * A step's timer (S1-E16-26).
 */
package tech.ghemotoc.android.reader

import kotlin.test.Test
import kotlin.test.assertEquals
import tech.ghemotoc.ui.reader.StepTimer
import tech.ghemotoc.ui.reader.TimerPhase

private const val START = 1_000_000L
private const val MINUTE = 60_000L

class StepTimerTest {
    private val running = StepTimer(minutes = 12).pressed(START)

    @Test
    fun `a timer starts with the step's whole time`() {
        assertEquals(TimerPhase.READY, StepTimer(12).phaseAt(START))
        assertEquals(TimerPhase.RUNNING, running.phaseAt(START))
        assertEquals(720, running.secondsLeftAt(START))
    }

    @Test
    fun `a timer stays right while the phone sleeps`() = assertEquals(480, running.secondsLeftAt(START + 4 * MINUTE))

    @Test
    fun `a paused timer goes on from where it stopped`() {
        val paused = running.pressed(START + 4 * MINUTE)
        assertEquals(TimerPhase.PAUSED, paused.phaseAt(START + 60 * MINUTE))
        val again = paused.pressed(START + 60 * MINUTE)
        assertEquals(480, again.secondsLeftAt(START + 60 * MINUTE))
    }

    @Test
    fun `a timer is done at its end and starts again with a press`() {
        val end = START + 12 * MINUTE
        assertEquals(TimerPhase.DONE, running.phaseAt(end))
        assertEquals(0, running.secondsLeftAt(end + MINUTE))
        assertEquals(720, running.pressed(end + MINUTE).secondsLeftAt(end + MINUTE))
    }
}
