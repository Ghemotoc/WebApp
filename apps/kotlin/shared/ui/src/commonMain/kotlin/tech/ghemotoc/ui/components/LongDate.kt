/*
 * A day in words, "23 December 2026" (APPS-ME-2) or "23 December" (S1-E16-31).
 * Who calls it: Settings › Delete account, the closing page, Write and the page of writing prompts.
 * The lists of followers and of a space's members use it too (S1-E16-105).
 * What it calls next: the month names Join free also uses.
 */
package tech.ghemotoc.ui.components

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.getString
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.rules.CalendarDay
import tech.ghemotoc.data.dayOf
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appProfile__longDate
import tech.ghemotoc.ui.resources.appWrite__dayAndMonth
import tech.ghemotoc.ui.signin.monthNames
import tech.ghemotoc.ui.stories.keptTogether
import kotlin.time.Instant

/** The day [moment] falls on for the reader, in the order their language writes it. */
@Composable
fun longDate(moment: Instant): String = longDate(dayOf(moment))

/** The same for a day that is the same for every reader. */
@Composable
fun longDate(day: CalendarDay): String {
    val month = stringResource(monthNames[day.month - 1])
    return stringResource(Res.string.appProfile__longDate, day.day.toString(), month, day.year.toString()).keepingTogether(day, month)
}

/** The same outside a screen, for words put together before they are drawn. */
suspend fun shownDay(day: CalendarDay): String {
    val month = getString(monthNames[day.month - 1])
    return getString(Res.string.appProfile__longDate, day.day.toString(), month, day.year.toString()).keepingTogether(day, month)
}

/** The day without its year, "14 November". */
@Composable
fun dayAndMonth(day: CalendarDay): String {
    val month = stringResource(monthNames[day.month - 1])
    return stringResource(Res.string.appWrite__dayAndMonth, day.day.toString(), month).keepingTogether(day, month)
}

/**
 * The same date, whose day and month never stand on two lines (S1-E16-50). A weekday before them or a
 * year after them may still go to another line.
 *
 * @param month the month's name, as it stands in this text.
 */
fun String.keepingTogether(day: CalendarDay, month: String): String {
    val start = indexOf(day.day.toString())
    val monthStart = indexOf(month)
    // Every language writes the day first; another order would stay as it is.
    if (start < 0 || monthStart < start) return this
    val end = monthStart + month.length
    return replaceRange(start, end, substring(start, end).keptTogether())
}
