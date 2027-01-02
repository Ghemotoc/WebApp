/*
 * The window that sets the writing timer (S1-E16-82; the website's TimerPanel, boards D29 to D29c).
 * Who calls it: EditorWindows, from "Timer" behind the three dots.
 * What it calls next: WritingTimer, which starts; TimerRow then shows it over the text.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.TimerSettings
import tech.ghemotoc.data.WritingTimer
import tech.ghemotoc.data.isWordTarget
import tech.ghemotoc.data.readTimerMinutes
import tech.ghemotoc.data.readWordTarget
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.CheckRow
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.TabsRow
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__timerClosing
import tech.ghemotoc.ui.resources.writingTimer__button
import tech.ghemotoc.ui.resources.writingTimer__countdown
import tech.ghemotoc.ui.resources.writingTimer__minutes
import tech.ghemotoc.ui.resources.writingTimer__minutesProblem
import tech.ghemotoc.ui.resources.writingTimer__optional
import tech.ghemotoc.ui.resources.writingTimer__sound
import tech.ghemotoc.ui.resources.writingTimer__start
import tech.ghemotoc.ui.resources.writingTimer__stopwatch
import tech.ghemotoc.ui.resources.writingTimer__targetProblem
import tech.ghemotoc.ui.resources.writingTimer__wordTarget
import tech.ghemotoc.ui.theme.GhemotocSpace

/** What the Minutes field holds at first. */
private const val USUAL_MINUTES = "25"

/** The longest number a field takes, as on the website. */
private const val MOST_DIGITS = 6

/** The place of Countdown in the two tabs; the other one is the stopwatch. */
private const val COUNTDOWN = 0

/**
 * Countdown or stopwatch, the minutes, the word target and the sound at the end.
 *
 * Start is never gray: pressed with a wrong number, it says under the fields what to write.
 *
 * @param timer starts with what is set here.
 * @param onClose the window goes, started or not.
 */
@Composable
fun TimerWindow(timer: WritingTimer, onClose: () -> Unit) {
    var kind by rememberSaveable { mutableStateOf(COUNTDOWN) }
    var minutes by rememberSaveable { mutableStateOf(USUAL_MINUTES) }
    var target by rememberSaveable { mutableStateOf("") }
    var hasSound by rememberSaveable { mutableStateOf(false) }
    var isChecked by rememberSaveable { mutableStateOf(false) }
    val isCountdown = kind == COUNTDOWN
    val areMinutesWrong = isCountdown && readTimerMinutes(minutes) == null
    val isTargetWrong = !isWordTarget(target)
    val start = {
        isChecked = true
        if (!areMinutesWrong && !isTargetWrong) {
            val length = if (isCountdown) readTimerMinutes(minutes) else null
            timer.start(TimerSettings(length, readWordTarget(target), hasSound && isCountdown))
            onClose()
        }
    }
    WindowPage(
        stringResource(Res.string.writingTimer__button),
        onClose,
        closesOnTapOutside = false,
        foot = {
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
                ButtonGroup { MainButton(stringResource(Res.string.writingTimer__start), start) }
                HintLine(stringResource(Res.string.appWrite__timerClosing))
            }
        },
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
            TabsRow(
                listOf(stringResource(Res.string.writingTimer__countdown), stringResource(Res.string.writingTimer__stopwatch)),
                kind,
                onPick = { kind = it },
            )
            BesideOrUnder {
                if (isCountdown) {
                    NumberField(Res.string.writingTimer__minutes, minutes, ImeAction.Next, it) { typed ->
                        minutes = typed
                        isChecked = false
                    }
                }
                NumberField(Res.string.writingTimer__wordTarget, target, ImeAction.Done, it, Res.string.writingTimer__optional, start) { typed ->
                    target = typed
                    isChecked = false
                }
            }
            when {
                isChecked && areMinutesWrong -> ProblemLine(stringResource(Res.string.writingTimer__minutesProblem))
                isChecked && isTargetWrong -> ProblemLine(stringResource(Res.string.writingTimer__targetProblem))
            }
            if (isCountdown) LastRow { CheckRow(stringResource(Res.string.writingTimer__sound), line = null, hasSound) { hasSound = it } }
        }
    }
}

/** The fields beside each other, or under each other with large text. @param fields gets the place of one field. */
@Composable
private fun BesideOrUnder(fields: @Composable (Modifier) -> Unit) {
    if (hasLargeText()) {
        Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) { fields(Modifier) }
    } else {
        Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium), verticalAlignment = Alignment.Bottom) { fields(Modifier.weight(1f)) }
    }
}

/** One whole number. @param onKeyboardDone what the last field's corner key does. */
@Composable
private fun NumberField(
    label: StringResource,
    value: String,
    corner: ImeAction,
    modifier: Modifier,
    placeholder: StringResource? = null,
    onKeyboardDone: (() -> Unit)? = null,
    onType: (String) -> Unit,
) = TextField(
    stringResource(label),
    value,
    { onType(it.take(MOST_DIGITS)) },
    modifier,
    typing = FieldTyping(KeyboardOptions(keyboardType = KeyboardType.Number, imeAction = corner), onKeyboardDone),
    placeholder = placeholder?.let { stringResource(it) },
)
