/*
 * The writing week: "3 of 4 writing days this week", the seven days and the streak (S1-E16-103; the
 * website's WritingWeekBody and WeekStrip).
 * Who calls it: WritingDaysScreen.
 * What it calls next: WritingDays.stateOf() for how a day is drawn.
 */
package tech.ghemotoc.ui.writingdays

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.WritingDay
import tech.ghemotoc.data.WritingDayState
import tech.ghemotoc.data.WritingDays
import tech.ghemotoc.data.WritingStreak
import tech.ghemotoc.data.stateOf
import tech.ghemotoc.ui.components.AppIcon
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.library.Weekday
import tech.ghemotoc.ui.library.weekdayOf
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.hub__hub__writingDays__day__rest
import tech.ghemotoc.ui.resources.hub__hub__writingDays__day__today
import tech.ghemotoc.ui.resources.hub__hub__writingDays__day__wrote
import tech.ghemotoc.ui.resources.hub__hub__writingDays__lastStreak
import tech.ghemotoc.ui.resources.hub__hub__writingDays__missedDay
import tech.ghemotoc.ui.resources.hub__hub__writingDays__noTargetThisWeek
import tech.ghemotoc.ui.resources.hub__hub__writingDays__ofTargetThisWeek
import tech.ghemotoc.ui.resources.hub__hub__writingDays__streak
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The week in words, in seven boxes, and the streak of a member who keeps one. */
@Composable
internal fun WritingWeek(days: WritingDays) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        SectionTitle(weekInWords(days))
        Row(Modifier.fillMaxWidth().height(IntrinsicSize.Min), Arrangement.spacedBy(GhemotocSpace.tiny)) {
            days.week.forEach { DayBox(it, days.stateOf(it), Modifier.weight(1f)) }
        }
        days.streak?.takeIf { days.showsStreak }?.let { HintLine(streakInWords(it)) }
        HintLine(stringResource(Res.string.hub__hub__writingDays__missedDay))
    }
}

@Composable
private fun weekInWords(days: WritingDays): String = when (val target = days.daysPerWeek) {
    null -> pluralStringResource(Res.plurals.hub__hub__writingDays__noTargetThisWeek, days.daysWritten, days.daysWritten)
    else -> stringResource(Res.string.hub__hub__writingDays__ofTargetThisWeek, days.daysWritten, target)
}

@Composable
private fun streakInWords(streak: WritingStreak): String {
    val words = if (streak.isRunning) Res.plurals.hub__hub__writingDays__streak else Res.plurals.hub__hub__writingDays__lastStreak
    return pluralStringResource(words, streak.days, streak.days)
}

/** One day; a screen reader hears "Monday, wrote". A tick, a thick line or dashes say it without color. */
@Composable
private fun DayBox(day: WritingDay, state: WritingDayState, modifier: Modifier) {
    val colors = GhemotocTokens.colors
    val weekday = weekdayOf(day.day)?.let { Weekday.entries[it] } ?: return
    val spoken = dayInWords(stringResource(weekday.whole), state)
    val short = stringResource(weekday.short)
    val color = when (state) {
        WritingDayState.Written -> colors.chipOnText
        WritingDayState.Today -> colors.heading
        WritingDayState.Rest, WritingDayState.Plain -> colors.meta
    }
    Column(
        modifier
            .fillMaxHeight()
            .heightIn(min = GhemotocSize.touch)
            .dayLook(state)
            .clearAndSetSemantics { contentDescription = spoken },
        Arrangement.Center,
        Alignment.CenterHorizontally,
    ) {
        // Seven names don't fit beside each other in the largest text, seven letters do.
        Text(
            if (hasLargeText()) short.take(1) else short,
            style = GhemotocText.meta,
            fontWeight = FontWeight.SemiBold.takeIf { state == WritingDayState.Today || state == WritingDayState.Written },
            color = color,
            maxLines = 1,
        )
        if (state == WritingDayState.Written) AppIcon(GhemotocIcons.Check, spokenName = null, size = GhemotocSize.pickTick, tint = color)
    }
}

@Composable
private fun dayInWords(weekday: String, state: WritingDayState): String = when (state) {
    WritingDayState.Written -> stringResource(Res.string.hub__hub__writingDays__day__wrote, weekday)
    WritingDayState.Today -> stringResource(Res.string.hub__hub__writingDays__day__today, weekday)
    WritingDayState.Rest -> stringResource(Res.string.hub__hub__writingDays__day__rest, weekday)
    WritingDayState.Plain -> weekday
}

/** Filled with words in it, a thick line today, dashes for a rest day, else a thin line. */
@Composable
private fun Modifier.dayLook(state: WritingDayState): Modifier {
    val colors = GhemotocTokens.colors
    return when (state) {
        WritingDayState.Written -> background(colors.chipOn, RoundedCornerShape(GhemotocRadii.field))
        WritingDayState.Today -> roundedLine(colors.accent, GhemotocFixed.lineThick)
        WritingDayState.Rest -> roundedLine(colors.controlBorder, GhemotocFixed.line, isDashed = true)
        WritingDayState.Plain -> roundedLine(colors.border, GhemotocFixed.line)
    }
}

/** A line around the box, drawn inside its edge; Compose's own border can't be dashed. */
private fun Modifier.roundedLine(color: Color, width: Dp, isDashed: Boolean = false): Modifier = drawBehind {
    val line = width.toPx()
    val dash = GhemotocFixed.chartDash.toPx()
    drawRoundRect(
        color,
        topLeft = Offset(line / 2, line / 2),
        size = Size(size.width - line, size.height - line),
        cornerRadius = CornerRadius(GhemotocRadii.field.toPx()),
        style = Stroke(line, pathEffect = if (isDashed) PathEffect.dashPathEffect(floatArrayOf(dash, dash)) else null),
    )
}
