/*
 * The button of a step's timer (S1-E16-26; boards K01b, K03 and K03b): "Start 12 min", "Pause,
 * 8 min left", "Go on" and "12 min done".
 * Who calls it: LayoutRowViews under a step, and CookView.
 * What it calls next: CookState for the time, and the phone's sound when a timer ends.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import kotlin.time.Duration.Companion.milliseconds
import kotlinx.coroutines.delay
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.platform.rememberTimerSound
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.recipes__cook__otherTimer
import tech.ghemotoc.ui.resources.recipes__timer__done
import tech.ghemotoc.ui.resources.recipes__timer__finished
import tech.ghemotoc.ui.resources.recipes__timer__pause
import tech.ghemotoc.ui.resources.recipes__timer__resume
import tech.ghemotoc.ui.resources.recipes__timer__start

/** How often a running timer looks at the clock. */
private val LookEvery = 500.milliseconds

private const val SECONDS_IN_MINUTE = 60

/** Where a timer's button stands, which decides how it looks. */
internal enum class TimerPlace {
    /** Under a step of the recipe. */
    PAGE,

    /** The step on screen in Cook view: the view's one main button. */
    COOKING,

    /** In Cook view, for a step that isn't on screen; it says which one. */
    OTHER_STEP,
}

/** The button for the step at [place], from 0. */
@Composable
internal fun StepTimerButton(cook: CookState, place: Int, minutes: Int, where: TimerPlace, modifier: Modifier = Modifier) {
    val timer = cook.timerOf(place, minutes)
    val phase = timer.phaseAt(cook.now)
    val words = timerWords(phase, minutes, timer.secondsLeftAt(cook.now))
    val shown = if (where == TimerPlace.OTHER_STEP) stringResource(Res.string.recipes__cook__otherTimer, place + 1, words) else words
    // The end is read out once, wherever the reader is; the minutes before it aren't.
    val isDone = phase == TimerPhase.DONE
    val spoken = if (isDone) stringResource(Res.string.recipes__timer__finished, place + 1, minutesText(minutes)) else null
    val told = if (isDone) modifier.semantics { liveRegion = LiveRegionMode.Polite } else modifier
    val press = { cook.pressTimer(place, minutes) }
    if (where == TimerPlace.COOKING) {
        MainButton(shown, press, told, spokenText = spoken)
    } else {
        QuietButton(shown, press, told, spokenText = spoken, isSmall = true)
    }
}

/** What the button says. */
@Composable
private fun timerWords(phase: TimerPhase, minutes: Int, secondsLeft: Int): String = when (phase) {
    TimerPhase.READY -> stringResource(Res.string.recipes__timer__start, minutesText(minutes))
    TimerPhase.RUNNING -> stringResource(Res.string.recipes__timer__pause, timeLeftText(secondsLeft))
    TimerPhase.PAUSED -> stringResource(Res.string.recipes__timer__resume, timeLeftText(secondsLeft))
    TimerPhase.DONE -> stringResource(Res.string.recipes__timer__done, minutesText(minutes))
}

/** "8 min", counted up; the last minute by the second, as "0:42". */
@Composable
private fun timeLeftText(seconds: Int): String =
    if (seconds > SECONDS_IN_MINUTE) minutesText((seconds + SECONDS_IN_MINUTE - 1) / SECONDS_IN_MINUTE) else clockText(seconds)

/** 42 as "0:42". */
internal fun clockText(seconds: Int): String =
    "${seconds / SECONDS_IN_MINUTE}:${(seconds % SECONDS_IN_MINUTE).toString().padStart(2, '0')}"

/** Keeps the timers on screen in step with the clock and sounds when one ends. */
@Composable
internal fun RunTimers(cook: CookState) {
    val sound = rememberTimerSound()
    val isRunning = cook.hasRunningTimer
    LaunchedEffect(cook, isRunning) {
        while (isRunning) {
            delay(LookEvery)
            if (cook.lookAtClock()) sound()
        }
    }
}
