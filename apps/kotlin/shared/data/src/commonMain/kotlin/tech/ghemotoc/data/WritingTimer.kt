/*
 * The writing timer: a countdown or a stopwatch beside the text, with an optional word target
 * (S1-E16-82). The same rules as the website's timer, src/features/writing-timer/lib (S1-E3-30).
 * Who calls it: WritingDesk keeps one, so the timer goes on from chapter to chapter; the editor's
 * TimerRow and TimerWindow show and change it.
 * What it calls next: nothing. Nothing is saved or sent: closing the app ends the timer.
 */
package tech.ghemotoc.data

import kotlin.time.Clock
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update

/** The longest countdown, in minutes. */
private const val LONGEST_COUNTDOWN = 180

private const val MILLIS_IN_SECOND = 1_000L
private const val MILLIS_IN_MINUTE = 60_000L

/** A sound that comes later than this after the end would only startle the writer. */
private const val LATEST_SOUND = 5_000L

/**
 * What the writer set.
 *
 * @property minutes the countdown's length, 1 to 180, or null for a stopwatch.
 * @property wordTarget words to write, or null without a target.
 * @property hasSound a short sound when a countdown ends; off unless the writer switches it on.
 */
data class TimerSettings(val minutes: Int?, val wordTarget: Int? = null, val hasSound: Boolean = false) {
    /** A countdown's whole length in milliseconds; a stopwatch has no end. */
    internal val length: Long get() = minutes?.let { it * MILLIS_IN_MINUTE } ?: Long.MAX_VALUE
}

/** Where a started timer stands. */
enum class TimerStatus { RUNNING, PAUSED, ENDED }

/**
 * A timer that was started. Every time is worked out from the phone's clock, never by counting
 * ticks, so it is right when the phone slept in between.
 *
 * @property runningSince when the current stretch started, in clock milliseconds; read only while running.
 * @property earlierMillis the milliseconds of the stretches before it.
 * @property ranOut true when a countdown ran out, false when the writer pressed Stop; read only once ended.
 */
data class TimerClock(
    val settings: TimerSettings,
    val status: TimerStatus,
    val runningSince: Long,
    val earlierMillis: Long = 0,
    val ranOut: Boolean = false,
) {
    /** The whole minutes that ran, for the result; 0 means "Less than a minute". */
    val minutesRun: Int get() = (earlierMillis / MILLIS_IN_MINUTE).toInt()

    /** The milliseconds that ran until [now], pauses left out: from 0 to the countdown's length. */
    fun millisRun(now: Long): Long {
        val stretch = if (status == TimerStatus.RUNNING) now - runningSince else 0
        // Never under 0: the phone's clock may be set back while the timer runs.
        return (earlierMillis + stretch).coerceIn(0, settings.length)
    }

    /** True once a running countdown has no time left. */
    fun hasRunOut(now: Long): Boolean = status == TimerStatus.RUNNING && millisRun(now) >= settings.length

    /** What the row shows: the seconds left of a countdown, or the seconds that ran on a stopwatch. */
    fun secondsShown(now: Long): Int {
        val run = millisRun(now)
        if (settings.minutes == null) return (run / MILLIS_IN_SECOND).toInt()
        // Counted up, so that 25 minutes start at 25:00.
        return ((settings.length - run + MILLIS_IN_SECOND - 1) / MILLIS_IN_SECOND).toInt()
    }

    internal fun paused(now: Long) = copy(status = TimerStatus.PAUSED, earlierMillis = millisRun(now))

    internal fun goingOn(now: Long) = copy(status = TimerStatus.RUNNING, runningSince = now)

    internal fun ended(now: Long) = copy(status = TimerStatus.ENDED, earlierMillis = millisRun(now), ranOut = hasRunOut(now))
}

/** One chapter's words: when the timer first saw it, and now. */
data class TimedWords(val atStart: Int, val now: Int)

/**
 * The timer and the words written while it is on.
 *
 * @property clock null while no timer was started, or after the writer closed the result.
 * @property story the story being written, by its address; the timer belongs to it.
 * @property chapters the words of each chapter that was open since Start, by its code.
 */
data class TimerPage(
    val clock: TimerClock? = null,
    val story: String? = null,
    val chapters: Map<String, TimedWords> = emptyMap(),
) {
    /** True while the words count: from Start to the end, pauses included. */
    val isCounting: Boolean get() = clock != null && clock.status != TimerStatus.ENDED

    /** The words added since Start in every chapter together; never under 0, whatever was deleted. */
    val words: Int get() = chapters.values.sumOf { it.now - it.atStart }.coerceAtLeast(0)
}

/** The one timer of the app. @param time the time now in milliseconds; a test passes its own. */
class WritingTimer(private val time: () -> Long = { Clock.System.now().toEpochMilliseconds() }) {
    private val kept = MutableStateFlow(TimerPage())

    /** The timer as it stands. */
    val page: StateFlow<TimerPage> = kept.asStateFlow()

    /** Starts a timer with [settings]; the words count from 0 again. */
    fun start(settings: TimerSettings) = kept.update { page ->
        TimerPage(TimerClock(settings, TimerStatus.RUNNING, runningSince = time()), page.story)
    }

    /** A chapter of [story] is open: a timer goes on from chapter to chapter, but not into another story. */
    fun openStory(story: String) = kept.update { page -> if (page.story == story) page else TimerPage(story = story) }

    fun pause() = changeClock { it.paused(time()) }

    fun goOn() = changeClock { it.goingOn(time()) }

    /** The writer ends it early; the result stays until [close]. */
    fun stop() = changeClock { it.ended(time()) }

    /** Takes the timer away. */
    fun close() = kept.update { TimerPage(story = it.story) }

    /**
     * Ends a countdown whose time is up.
     *
     * @return true when the page should sound: once, when the writer asked for it, and not long
     *   after the end, such as when the phone wakes up.
     */
    fun lookAtClock(): Boolean {
        val now = time()
        val clock = kept.value.clock?.takeIf { it.hasRunOut(now) } ?: return false
        stop()
        val lateBy = clock.earlierMillis + now - clock.runningSince - clock.settings.length
        return clock.settings.hasSound && lateBy < LATEST_SOUND
    }

    /** The seconds the row shows now; 0 without a timer. */
    fun secondsShown(): Int = kept.value.clock?.secondsShown(time()) ?: 0

    /** Chapter [code] has [words] words now; the first number after Start is where it began. */
    fun noteWords(code: String, words: Int) = kept.update { page ->
        if (!page.isCounting) return@update page
        val began = page.chapters[code]?.atStart ?: words
        page.copy(chapters = page.chapters + (code to TimedWords(began, words)))
    }

    private fun changeClock(change: (TimerClock) -> TimerClock) = kept.update { page ->
        // Once it ended, only a new start changes it.
        if (page.isCounting) page.copy(clock = page.clock?.let(change)) else page
    }
}

/** A whole number made of digits only, or null. */
private fun wholeNumber(typed: String): Int? = typed.trim().takeIf { text -> text.all { it in '0'..'9' } }?.toIntOrNull()

/** The countdown's minutes in [typed], 1 to 180, or null when the field is empty or wrong. */
fun readTimerMinutes(typed: String): Int? = wholeNumber(typed)?.takeIf { it in 1..LONGEST_COUNTDOWN }

/** Whether [typed] can be a word target: empty for none, or 1 and more. */
fun isWordTarget(typed: String): Boolean = typed.isBlank() || readWordTarget(typed) != null

/** The word target in [typed], or null when it is empty or wrong; [isWordTarget] tells them apart. */
fun readWordTarget(typed: String): Int? = wholeNumber(typed)?.takeIf { it >= 1 }
