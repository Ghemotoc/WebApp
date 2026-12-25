/*
 * A day in words, "23 December 2026" (APPS-ME-2) or "23 December" (S1-E16-31).
 * Who calls it: Settings › Delete account, the closing page, Write and the page of writing prompts.
 * What it calls next: the month names Join free also uses.
 */
package tech.ghemotoc.ui.components

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.rules.CalendarDay
import tech.ghemotoc.data.dayOf
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appProfile__longDate
import tech.ghemotoc.ui.resources.appWrite__dayAndMonth
import tech.ghemotoc.ui.signin.monthNames
import kotlin.time.Instant

/** The day [moment] falls on for the reader, in the order their language writes it. */
@Composable
fun longDate(moment: Instant): String = longDate(dayOf(moment))

/** The same for a day that is the same for every reader. */
@Composable
fun longDate(day: CalendarDay): String {
    val month = stringResource(monthNames[day.month - 1])
    return stringResource(Res.string.appProfile__longDate, day.day.toString(), month, day.year.toString())
}

/** The day without its year, "14 November". */
@Composable
fun dayAndMonth(day: CalendarDay): String =
    stringResource(Res.string.appWrite__dayAndMonth, day.day.toString(), stringResource(monthNames[day.month - 1]))
