/*
 * Minutes read in the last seven days, against the member's target (APPS-LIB-1; board X18).
 * Who calls it: HistoryPart; while reading days are off it shows the invitation instead (S1-E16-109).
 * What it calls next: the chart's rules in ReadingDays.kt.
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.text.font.FontWeight
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ContentCard
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__dayShort__fri
import tech.ghemotoc.ui.resources.appLibrary__dayShort__mon
import tech.ghemotoc.ui.resources.appLibrary__dayShort__sat
import tech.ghemotoc.ui.resources.appLibrary__dayShort__sun
import tech.ghemotoc.ui.resources.appLibrary__dayShort__thu
import tech.ghemotoc.ui.resources.appLibrary__dayShort__tue
import tech.ghemotoc.ui.resources.appLibrary__dayShort__wed
import tech.ghemotoc.ui.resources.appLibrary__day__fri
import tech.ghemotoc.ui.resources.appLibrary__day__mon
import tech.ghemotoc.ui.resources.appLibrary__day__sat
import tech.ghemotoc.ui.resources.appLibrary__day__sun
import tech.ghemotoc.ui.resources.appLibrary__day__thu
import tech.ghemotoc.ui.resources.appLibrary__day__tue
import tech.ghemotoc.ui.resources.appLibrary__day__wed
import tech.ghemotoc.ui.resources.appLibrary__reminderAt
import tech.ghemotoc.ui.resources.appLibrary__target
import tech.ghemotoc.ui.resources.library__habit__changeTarget
import tech.ghemotoc.ui.resources.library__habit__chartDay
import tech.ghemotoc.ui.resources.library__habit__heading
import tech.ghemotoc.ui.resources.library__habit__offBody
import tech.ghemotoc.ui.resources.library__habit__todayBar
import tech.ghemotoc.ui.resources.library__habit__todayMinutes
import tech.ghemotoc.ui.resources.library__habit__todayOf
import tech.ghemotoc.ui.resources.library__habit__turnOn
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** A weekday's whole name, for screen readers, and its short one under the bar. */
internal enum class Weekday(val whole: StringResource, val short: StringResource) {
    Monday(Res.string.appLibrary__day__mon, Res.string.appLibrary__dayShort__mon),
    Tuesday(Res.string.appLibrary__day__tue, Res.string.appLibrary__dayShort__tue),
    Wednesday(Res.string.appLibrary__day__wed, Res.string.appLibrary__dayShort__wed),
    Thursday(Res.string.appLibrary__day__thu, Res.string.appLibrary__dayShort__thu),
    Friday(Res.string.appLibrary__day__fri, Res.string.appLibrary__dayShort__fri),
    Saturday(Res.string.appLibrary__day__sat, Res.string.appLibrary__dayShort__sat),
    Sunday(Res.string.appLibrary__day__sun, Res.string.appLibrary__dayShort__sun),
}

/** The box: heading, target, chart, and today in words. */
@Composable
internal fun ReadingDaysBox(habit: ReadingHabitAnswer, onChange: () -> Unit) {
    ContentCard(gap = GhemotocSpace.medium, endsInLink = true) {
        Column {
            SectionTitle(stringResource(Res.string.library__habit__heading))
            if (habit.target != null) MetaText(stringResource(Res.string.appLibrary__target, habit.target))
        }
        DaysChart(habit)
        Column {
            MetaText(todayLine(habit))
            LinkButton(stringResource(Res.string.library__habit__changeTarget), onChange)
        }
    }
}

/** The same place while reading days are off: what they are and the way to turn them on. */
@Composable
internal fun ReadingDaysInvite(onOpen: () -> Unit) {
    ContentCard(endsInLink = true) {
        SectionTitle(stringResource(Res.string.library__habit__heading))
        MetaText(stringResource(Res.string.library__habit__offBody))
        LinkButton(stringResource(Res.string.library__habit__turnOn), onOpen)
    }
}

/** "18 of 20 minutes today · Reminder at 19:00". */
@Composable
private fun todayLine(habit: ReadingHabitAnswer): String {
    val minutes = habit.minutesToday
    val today = if (habit.target == null) {
        pluralStringResource(Res.plurals.library__habit__todayMinutes, minutes, minutes)
    } else {
        stringResource(Res.string.library__habit__todayOf, minutes, habit.target)
    }
    val time = habit.reminderTime.takeIf { habit.remindersOn }
    return metaLine(today, time?.let { stringResource(Res.string.appLibrary__reminderAt, it) })
}

/** Seven bars; the last one is today. */
@Composable
private fun DaysChart(habit: ReadingHabitAnswer) {
    val top = chartTop(habit)
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.Bottom) {
        habit.lastSevenDays.forEachIndexed { index, day ->
            val isToday = index == habit.lastSevenDays.lastIndex
            DayBar(day, isToday, top, habit.target)
        }
    }
}

/** One day: the minutes, the bar and the weekday; screen readers hear "Monday: 12 minutes". */
@Composable
private fun RowScope.DayBar(day: ReadingDayAnswer, isToday: Boolean, top: Int, target: Int?) {
    val colors = GhemotocTokens.colors
    val weekday = weekdayOf(day.day)?.let { Weekday.entries[it] }
    val today = stringResource(Res.string.library__habit__todayBar)
    val spokenDay = if (isToday || weekday == null) today else stringResource(weekday.whole)
    val spoken = pluralStringResource(Res.plurals.library__habit__chartDay, day.minutes, spokenDay, day.minutes)
    val shortDay = if (isToday || weekday == null) today else stringResource(weekday.short)
    Column(
        Modifier.weight(1f).clearAndSetSemantics { contentDescription = spoken },
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny),
    ) {
        BarText(day.minutes.toString(), isToday)
        Box(
            Modifier.fillMaxWidth().height(GhemotocSize.chart).targetLine(target, top, colors.controlBorder),
            contentAlignment = Alignment.BottomCenter,
        ) {
            // A day with no reading keeps a thin foot, so the week still shows seven days.
            val height = maxOf(GhemotocSize.chart * shareOfChart(day.minutes, top), GhemotocFixed.chartShortestBar)
            val shape = RoundedCornerShape(topStart = GhemotocFixed.cornerChartBar, topEnd = GhemotocFixed.cornerChartBar)
            Box(Modifier.width(GhemotocSize.chartBarWidth).height(height).background(if (isToday) colors.accent else colors.controlBorder, shape))
        }
        BarText(shortDay, isToday)
    }
}

/** A number or a weekday at a bar; today's in bold, so colour is never the only sign. */
@Composable
private fun BarText(text: String, isToday: Boolean) {
    Text(
        text,
        style = GhemotocText.meta,
        fontWeight = if (isToday) FontWeight.SemiBold else null,
        color = if (isToday) GhemotocTokens.colors.heading else GhemotocTokens.colors.meta,
        maxLines = 1,
    )
}

/** The dashed line at the target; each day draws its part and together they cross the chart. */
private fun Modifier.targetLine(target: Int?, top: Int, color: Color): Modifier {
    if (target == null) return this
    return drawBehind {
        val y = size.height * (1f - shareOfChart(target, top))
        val dash = GhemotocFixed.chartDash.toPx()
        drawLine(
            color,
            Offset(0f, y),
            Offset(size.width, y),
            strokeWidth = GhemotocFixed.line.toPx(),
            pathEffect = PathEffect.dashPathEffect(floatArrayOf(dash, dash)),
        )
    }
}
