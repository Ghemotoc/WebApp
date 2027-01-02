/*
 * The row of a started writing timer, between the editor's bar and the text (S1-E16-82; the
 * website's TimerRow, boards D30 to D32).
 * Who calls it: OpenSheet in ChapterEditorScreen.kt, on every page that is written in the app.
 * What it calls next: WritingTimer in WritingDesk, which goes on from chapter to chapter.
 *
 * The words stand on a line of their own under the time on a phone, and beside it on a wide page. The
 * number of lines never changes while somebody types, so the text under it stays where it is.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.isTraversalGroup
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import kotlin.time.Duration.Companion.milliseconds
import kotlinx.coroutines.delay
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.rules.groupedNumber
import tech.ghemotoc.data.TimerClock
import tech.ghemotoc.data.TimerPage
import tech.ghemotoc.data.TimerStatus
import tech.ghemotoc.data.WritingTimer
import tech.ghemotoc.ui.components.AppIcon
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.platform.rememberTimerSound
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.writingTimer__continue
import tech.ghemotoc.ui.resources.writingTimer__counted__minutes
import tech.ghemotoc.ui.resources.writingTimer__counted__words
import tech.ghemotoc.ui.resources.writingTimer__counted__wordsWritten
import tech.ghemotoc.ui.resources.writingTimer__left
import tech.ghemotoc.ui.resources.writingTimer__pause
import tech.ghemotoc.ui.resources.writingTimer__paused
import tech.ghemotoc.ui.resources.writingTimer__reader__close
import tech.ghemotoc.ui.resources.writingTimer__reader__ended
import tech.ghemotoc.ui.resources.writingTimer__reader__started
import tech.ghemotoc.ui.resources.writingTimer__startAgain
import tech.ghemotoc.ui.resources.writingTimer__stop
import tech.ghemotoc.ui.resources.writingTimer__stopwatch
import tech.ghemotoc.ui.resources.writingTimer__targetReached
import tech.ghemotoc.ui.resources.writingTimer__underAMinute
import tech.ghemotoc.ui.resources.writingTimer__wordsOfTarget
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Four looks a second, so the time never skips one. */
private val LookEvery = 250.milliseconds

private const val SECONDS_IN_MINUTE = 60
private const val MINUTES_IN_HOUR = 60

/** Digits of one width, so the words beside the time don't move each second. */
private const val EVEN_DIGITS = "tnum"

/** Stands in for the time while the sentence around it is cut. */
private const val TIME_PLACE = "|"

/** True while a timer runs or is paused, so there is none to set. */
@Composable
internal fun isTimerCounting(): Boolean = LocalGhemotocBackend.current.writingDesk.timer.page.collectAsState().value.isCounting

/**
 * Tells the timer which [story] is open and how many words chapter [code] has now. Without a timer
 * the text isn't read at all.
 */
@Composable
internal fun CountTimedWords(story: String, code: String, countWords: (() -> Int)?) {
    val timer = LocalGhemotocBackend.current.writingDesk.timer
    LaunchedEffect(timer, story) { timer.openStory(story) }
    val page by timer.page.collectAsState()
    if (countWords == null || !page.isCounting) return
    // What is typed draws this again, so it is always the newest number.
    val words = countWords()
    LaunchedEffect(timer, code, words) { timer.noteWords(code, words) }
}

/** The row; nothing while no timer was started. */
@Composable
fun TimerRow(timer: WritingTimer) {
    val page by timer.page.collectAsState()
    val clock = page.clock ?: return
    RunTimer(timer, clock)
    val colors = GhemotocTokens.colors
    Column(Modifier.fillMaxWidth().background(colors.surfaceBox).semantics { isTraversalGroup = true }) {
        BoxWithConstraints(Modifier.fillMaxWidth()) {
            val hasOwnLines = hasLargeText() || maxWidth < GhemotocFixed.timerRowFrom
            RowParts(timer, page, clock, isWide = !hasOwnLines && maxWidth >= GhemotocFixed.smallTabletFrom, hasOwnLines)
        }
        HorizontalDivider(color = colors.border)
    }
}

/**
 * The time, the words and the buttons.
 *
 * @param isWide the words beside the time, with the target's bar.
 * @param hasOwnLines the buttons under the words, where a narrow page or large text leaves no room beside the time.
 */
@Composable
private fun RowParts(timer: WritingTimer, page: TimerPage, clock: TimerClock, isWide: Boolean, hasOwnLines: Boolean) = Column(
    Modifier.fillMaxWidth().padding(horizontal = GhemotocSpace.large, vertical = GhemotocSpace.small),
    verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
) {
    Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium), verticalAlignment = Alignment.CenterVertically) {
        SpokenIcon(page, clock)
        if (isWide) {
            TimeText(timer, clock)
            Box(Modifier.weight(1f)) { Words(page, clock, isWide = true) }
        } else {
            Column(Modifier.weight(1f)) {
                TimeText(timer, clock)
                Words(page, clock, isWide = false)
            }
        }
        if (!hasOwnLines) RowButtons(timer, clock)
    }
    if (hasOwnLines) {
        Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small), verticalAlignment = Alignment.CenterVertically) {
            RowButtons(timer, clock, Modifier.weight(1f))
        }
    }
}

/** Ends a countdown on time and sounds then, if the writer asked for it. */
@Composable
private fun RunTimer(timer: WritingTimer, clock: TimerClock) {
    val sound = rememberTimerSound()
    LaunchedEffect(timer, clock) {
        while (clock.status == TimerStatus.RUNNING) {
            if (timer.lookAtClock()) sound()
            delay(LookEvery)
        }
    }
}

/**
 * The timer's drawing. A screen reader hears the start and the end through it, and never the
 * seconds in between.
 */
@Composable
private fun SpokenIcon(page: TimerPage, clock: TimerClock) {
    val spoken = if (clock.status == TimerStatus.ENDED) {
        val minutes = minutesRunText(clock)
        val words = writtenText(page.words)
        // "Time's up" only when it is; after Stop the result alone is enough.
        if (clock.ranOut) stringResource(Res.string.writingTimer__reader__ended, minutes, words) else "$minutes, $words."
    } else {
        val length = clock.settings.minutes?.let { minutesCounted(it) } ?: stringResource(Res.string.writingTimer__stopwatch)
        stringResource(Res.string.writingTimer__reader__started, length)
    }
    Box(
        Modifier.clearAndSetSemantics {
            contentDescription = spoken
            liveRegion = LiveRegionMode.Polite
        },
    ) { AppIcon(GhemotocIcons.Timer, spokenName = null, size = GhemotocSize.icon, tint = GhemotocTokens.colors.heading) }
}

/** "18:42 left", "18:42 Paused", a stopwatch's "06:18", or the minutes of the result. */
@Composable
private fun TimeText(timer: WritingTimer, clock: TimerClock) {
    if (clock.status == TimerStatus.ENDED) return LargeTime(minutesRunText(clock))
    var seconds by remember(timer, clock) { mutableIntStateOf(timer.secondsShown()) }
    LaunchedEffect(timer, clock) {
        while (clock.status == TimerStatus.RUNNING) {
            seconds = timer.secondsShown()
            delay(LookEvery)
        }
    }
    // Some languages write "18:42 left", others "Noch 18:42".
    val around = when {
        clock.status == TimerStatus.PAUSED -> listOf("", stringResource(Res.string.writingTimer__paused))
        clock.settings.minutes == null -> listOf("", "")
        else -> stringResource(Res.string.writingTimer__left, TIME_PLACE).split(TIME_PLACE)
    }
    Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small), verticalAlignment = Alignment.CenterVertically) {
        SmallWords(around.first().trim())
        LargeTime(timerText(seconds))
        SmallWords(around.last().trim())
    }
}

@Composable
private fun LargeTime(text: String) =
    Text(text, style = GhemotocText.timer.copy(fontFeatureSettings = EVEN_DIGITS), color = GhemotocTokens.colors.heading)

@Composable
private fun SmallWords(text: String) {
    if (text.isNotEmpty()) Text(text, style = GhemotocText.meta, color = GhemotocTokens.colors.onCard)
}

/** "212 words", "212 of 500 words", "Target reached", or "438 words written" at the end. */
@Composable
private fun Words(page: TimerPage, clock: TimerClock, isWide: Boolean) {
    val target = clock.settings.wordTarget
    val words = page.words
    val written = groupedNumber(words, interfaceLanguage())
    when {
        clock.status == TimerStatus.ENDED -> SmallWords(writtenText(words))
        target == null -> SmallWords(pluralStringResource(Res.plurals.writingTimer__counted__words, words, written))
        words >= target -> TargetReached()
        else -> Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium), verticalAlignment = Alignment.CenterVertically) {
            if (isWide) TargetBar(words.toFloat() / target)
            SmallWords(stringResource(Res.string.writingTimer__wordsOfTarget, written, groupedNumber(target, interfaceLanguage())))
        }
    }
}

@Composable
private fun TargetReached() = Row(
    horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny),
    verticalAlignment = Alignment.CenterVertically,
) {
    AppIcon(GhemotocIcons.Check, spokenName = null, size = GhemotocSize.iconSmall, tint = GhemotocTokens.colors.heading)
    Text(stringResource(Res.string.writingTimer__targetReached), style = GhemotocText.meta, color = GhemotocTokens.colors.heading)
}

/** How far the words are; the words beside it say the same. */
@Composable
private fun TargetBar(share: Float) = Box(
    Modifier.width(GhemotocSize.timerBar)
        .height(GhemotocFixed.progressLine)
        .clip(RoundedCornerShape(GhemotocFixed.cornerProgress))
        .background(GhemotocTokens.colors.border),
) { Box(Modifier.fillMaxWidth(share).fillMaxHeight().background(GhemotocTokens.colors.heading)) }

/** Pause or Continue with Stop; at the end Start again with the cross. @param modifier the width of each button with words. */
@Composable
private fun RowButtons(timer: WritingTimer, clock: TimerClock, modifier: Modifier = Modifier) {
    when (clock.status) {
        TimerStatus.RUNNING -> SmallButton(Res.string.writingTimer__pause, timer::pause, modifier)
        TimerStatus.PAUSED -> SmallButton(Res.string.writingTimer__continue, timer::goOn, modifier)
        TimerStatus.ENDED -> SmallButton(Res.string.writingTimer__startAgain, { timer.start(clock.settings) }, modifier)
    }
    if (clock.status == TimerStatus.ENDED) {
        IconButton(GhemotocIcons.Close, stringResource(Res.string.writingTimer__reader__close), timer::close)
    } else {
        SmallButton(Res.string.writingTimer__stop, timer::stop, modifier)
    }
}

@Composable
private fun SmallButton(word: StringResource, onPress: () -> Unit, modifier: Modifier) =
    QuietButton(stringResource(word), onPress, modifier, isSmall = true)

/** "25 minutes", or "Less than a minute". */
@Composable
private fun minutesRunText(clock: TimerClock): String =
    if (clock.minutesRun == 0) stringResource(Res.string.writingTimer__underAMinute) else minutesCounted(clock.minutesRun)

@Composable
private fun minutesCounted(minutes: Int): String = pluralStringResource(Res.plurals.writingTimer__counted__minutes, minutes, minutes)

@Composable
private fun writtenText(words: Int): String =
    pluralStringResource(Res.plurals.writingTimer__counted__wordsWritten, words, groupedNumber(words, interfaceLanguage()))

/** Seconds as "18:42", and with hours as "1:05:09". */
fun timerText(seconds: Int): String {
    val twoDigits = { value: Int -> value.toString().padStart(2, '0') }
    val minutes = seconds / SECONDS_IN_MINUTE
    val minutesAndSeconds = "${twoDigits(minutes % MINUTES_IN_HOUR)}:${twoDigits(seconds % SECONDS_IN_MINUTE)}"
    return if (minutes < MINUTES_IN_HOUR) minutesAndSeconds else "${minutes / MINUTES_IN_HOUR}:$minutesAndSeconds"
}
