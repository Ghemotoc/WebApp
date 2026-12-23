/*
 * One step's timer in a recipe (S1-E16-26; the website's useStepTimer.ts). It counts down from the
 * step's minutes, can pause and go on, and stops at the end: it never moves to the next step.
 * Who calls it: CookState, which keeps the timers, and StepTimerButton, which shows one.
 * What it calls next: nothing; tested in StepTimerTest.
 *
 * The end is a moment on the clock, not a count of seconds, so a timer stays right while the phone
 * sleeps or the app is closed.
 */
package tech.ghemotoc.ui.reader

import kotlinx.serialization.Serializable

private const val MILLIS_IN_SECOND = 1000L
private const val SECONDS_IN_MINUTE = 60

/** Where a timer is. */
enum class TimerPhase { READY, RUNNING, PAUSED, DONE }

/**
 * The timer.
 *
 * @property minutes the step's whole time.
 * @property endsAt when it ends, in milliseconds of the clock; null while it doesn't run.
 * @property secondsLeft what is left while it is paused.
 */
@Serializable
data class StepTimer(val minutes: Int, val endsAt: Long? = null, val secondsLeft: Int? = null) {
    /** Where it is at the moment [now]. */
    fun phaseAt(now: Long): TimerPhase = when {
        endsAt != null -> if (now < endsAt) TimerPhase.RUNNING else TimerPhase.DONE
        secondsLeft != null -> TimerPhase.PAUSED
        else -> TimerPhase.READY
    }

    /** The seconds left at [now], counted up to a whole one. */
    fun secondsLeftAt(now: Long): Int = when {
        endsAt != null -> ((endsAt - now + MILLIS_IN_SECOND - 1) / MILLIS_IN_SECOND).coerceAtLeast(0).toInt()
        else -> secondsLeft ?: (minutes * SECONDS_IN_MINUTE)
    }

    /** What one press does: start, pause, go on, or start again after the end. */
    fun pressed(now: Long): StepTimer = when (phaseAt(now)) {
        TimerPhase.RUNNING -> StepTimer(minutes, secondsLeft = secondsLeftAt(now))
        TimerPhase.DONE -> StepTimer(minutes).runningFrom(now)
        TimerPhase.READY, TimerPhase.PAUSED -> runningFrom(now)
    }

    private fun runningFrom(now: Long) = StepTimer(minutes, endsAt = now + secondsLeftAt(now) * MILLIS_IN_SECOND)
}
