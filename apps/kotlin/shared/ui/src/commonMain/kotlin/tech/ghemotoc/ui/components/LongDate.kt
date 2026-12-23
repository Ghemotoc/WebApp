/*
 * A day in words, "23 December 2026" (APPS-ME-2).
 * Who calls it: Settings › Delete account and the closing page.
 * What it calls next: the month names Join free also uses.
 */
package tech.ghemotoc.ui.components

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.dayOf
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appProfile__longDate
import tech.ghemotoc.ui.signin.monthNames
import kotlin.time.Instant

/** The day [moment] falls on for the reader, in the order their language writes it. */
@Composable
fun longDate(moment: Instant): String {
    val day = dayOf(moment)
    val month = stringResource(monthNames[day.month - 1])
    return stringResource(Res.string.appProfile__longDate, day.day.toString(), month, day.year.toString())
}
