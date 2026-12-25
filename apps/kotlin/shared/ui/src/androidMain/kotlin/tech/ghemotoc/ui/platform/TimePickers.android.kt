/*
 * Material's calendar and clock, each in a dialog with Cancel and OK (S1-E16-14; boards X25, X25b).
 * Who calls it: the Publish window, through the expect functions in commonMain.
 * What it calls next: Material 3. Its own words come in the phone's language.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.foundation.layout.padding
import androidx.compose.material3.DatePicker
import androidx.compose.material3.DatePickerDefaults
import androidx.compose.material3.DatePickerDialog
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.SelectableDates
import androidx.compose.material3.TimePicker
import androidx.compose.material3.TimePickerDialog
import androidx.compose.material3.TimePickerDialogDefaults
import androidx.compose.material3.TimePickerDisplayMode
import androidx.compose.material3.rememberDatePickerState
import androidx.compose.material3.rememberTimePickerState
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import tech.ghemotoc.core.rules.CalendarDay
import tech.ghemotoc.data.DaysToPick
import tech.ghemotoc.data.PickedTime
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneOffset

/** The calendar; it counts in days of UTC, whatever the phone's own zone is. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
actual fun DayPicker(picked: PickedTime, days: DaysToPick, onPick: (PickedTime) -> Unit, onClose: () -> Unit) {
    val state = rememberDatePickerState(
        initialSelectedDateMillis = picked.day.toMillis(),
        yearRange = days.first.year..days.last.year,
        selectableDates = DaysBetween(days),
    )
    val colors = DatePickerDefaults.colors(containerColor = GhemotocTokens.colors.surfaceDialog)
    DatePickerDialog(
        onDismissRequest = onClose,
        confirmButton = {
            OkButton {
                state.selectedDateMillis?.let { onPick(picked.copy(day = dayOfMillis(it))) }
                onClose()
            }
        },
        dismissButton = { CancelButton(onClose) },
        colors = colors,
    ) {
        // The board has the month and its days only: no typing, and no second name of the day.
        DatePicker(state, colors = colors, title = null, headline = null, showModeToggle = false)
    }
}

/** The clock, with 24 hours. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
actual fun ClockPicker(picked: PickedTime, onPick: (PickedTime) -> Unit, onClose: () -> Unit) {
    val state = rememberTimePickerState(picked.hour, picked.minute, is24Hour = true)
    TimePickerDialog(
        onDismissRequest = onClose,
        confirmButton = {
            OkButton {
                onPick(picked.copy(hour = state.hour, minute = state.minute))
                onClose()
            }
        },
        title = { TimePickerDialogDefaults.Title(TimePickerDisplayMode.Picker) },
        dismissButton = { CancelButton(onClose) },
        containerColor = GhemotocTokens.colors.surfaceDialog,
    ) { TimePicker(state) }
}

/** Only the days a chapter can go out on. */
@OptIn(ExperimentalMaterial3Api::class)
private class DaysBetween(private val days: DaysToPick) : SelectableDates {
    override fun isSelectableDate(utcTimeMillis: Long): Boolean = utcTimeMillis in days.first.toMillis()..days.last.toMillis()
}

@Composable
private fun OkButton(onClick: () -> Unit) =
    LinkButton(stringResource(android.R.string.ok), onClick, Modifier.padding(horizontal = GhemotocSpace.medium))

@Composable
private fun CancelButton(onClick: () -> Unit) =
    LinkButton(stringResource(android.R.string.cancel), onClick, Modifier.padding(horizontal = GhemotocSpace.medium))

/** The start of the day in UTC, which is how Material counts days. */
private fun CalendarDay.toMillis(): Long =
    LocalDate.of(year, month, day).atStartOfDay(ZoneOffset.UTC).toInstant().toEpochMilli()

private fun dayOfMillis(millis: Long): CalendarDay {
    val date = Instant.ofEpochMilli(millis).atZone(ZoneOffset.UTC).toLocalDate()
    return CalendarDay(date.year, date.monthValue, date.dayOfMonth)
}
