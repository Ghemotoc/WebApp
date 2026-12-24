/*
 * Each phone's own way to pick a day and a time (S1-E16-14; boards X25 and X25b).
 * Who calls it: the Publish window, for a chapter that goes out later.
 * What it calls next: androidMain draws Material's calendar and clock in a dialog; iosMain draws
 * Apple's calendar and wheels under the row that opened them.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import tech.ghemotoc.data.DaysToPick
import tech.ghemotoc.data.PickedTime

/**
 * The calendar.
 *
 * @param picked the day it opens on.
 * @param days the days that can be picked.
 * @param onPick a day was picked; the time stays as it was.
 * @param onClose the writer is done with a dialog; Apple's calendar has no such button.
 */
@Composable
expect fun DayPicker(picked: PickedTime, days: DaysToPick, onPick: (PickedTime) -> Unit, onClose: () -> Unit)

/**
 * The clock.
 *
 * @param picked the time it opens on.
 * @param onPick a time was picked; the day stays as it was.
 * @param onClose the writer is done with a dialog; Apple's wheels have no such button.
 */
@Composable
expect fun ClockPicker(picked: PickedTime, onPick: (PickedTime) -> Unit, onClose: () -> Unit)
