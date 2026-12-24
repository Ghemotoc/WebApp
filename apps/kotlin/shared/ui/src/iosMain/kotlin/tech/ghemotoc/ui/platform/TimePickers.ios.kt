/*
 * Apple's calendar and time wheels, under the row that opened them, as Apple's own apps do
 * (S1-E16-14; boards X25 and X25b of the iPhone).
 * Who calls it: the Publish window, through the expect functions in commonMain.
 * What it calls next: UIKit's UIDatePicker. A pick counts at once, so there is no OK.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.viewinterop.UIKitView
import platform.Foundation.NSDate
import platform.Foundation.dateWithTimeIntervalSince1970
import platform.Foundation.timeIntervalSince1970
import platform.UIKit.UIAction
import platform.UIKit.UIControlEventValueChanged
import platform.UIKit.UIDatePicker
import platform.UIKit.UIDatePickerMode
import platform.UIKit.UIDatePickerStyle
import tech.ghemotoc.core.rules.CalendarDay
import tech.ghemotoc.data.DaysToPick
import tech.ghemotoc.data.PickedTime
import tech.ghemotoc.data.momentOf
import tech.ghemotoc.data.pickedTimeOf
import tech.ghemotoc.ui.theme.GhemotocSize
import kotlin.time.Instant

/** The month calendar. */
@Composable
actual fun DayPicker(picked: PickedTime, days: DaysToPick, onPick: (PickedTime) -> Unit, onClose: () -> Unit) {
    ApplePicker(
        picked,
        GhemotocSize.pickerCalendar,
        setUp = {
            datePickerMode = UIDatePickerMode.UIDatePickerModeDate
            preferredDatePickerStyle = UIDatePickerStyle.UIDatePickerStyleInline
            minimumDate = startOf(days.first)
            maximumDate = endOf(days.last)
        },
        // The calendar hands back the picked time too; only its day is new.
        onPick = { onPick(picked.copy(day = it.day)) },
    )
}

/** The wheels. */
@Composable
actual fun ClockPicker(picked: PickedTime, onPick: (PickedTime) -> Unit, onClose: () -> Unit) {
    ApplePicker(
        picked,
        GhemotocSize.pickerWheels,
        setUp = {
            datePickerMode = UIDatePickerMode.UIDatePickerModeTime
            preferredDatePickerStyle = UIDatePickerStyle.UIDatePickerStyleWheels
        },
        onPick = { onPick(picked.copy(hour = it.hour, minute = it.minute)) },
    )
}

/** Apple's control in the window; [setUp] says which of its forms it takes. */
@Composable
private fun ApplePicker(picked: PickedTime, height: Dp, setUp: UIDatePicker.() -> Unit, onPick: (PickedTime) -> Unit) {
    // The control is made once, so it always calls the newest function.
    val newestOnPick by rememberUpdatedState(onPick)
    UIKitView(
        factory = {
            UIDatePicker().apply {
                setUp()
                momentOf(picked)?.let { setDate(it.toDate(), animated = false) }
                val tell = UIAction.actionWithHandler { action ->
                    (action?.sender as? UIDatePicker)?.let { newestOnPick(pickedTimeOf(it.date.toMoment())) }
                }
                addAction(tell, forControlEvents = UIControlEventValueChanged)
            }
        },
        modifier = Modifier.fillMaxWidth().height(height),
    )
}

private const val LAST_HOUR = 23
private const val LAST_MINUTE = 59

/** The first minute of [day]: the picked time counts too, so a later limit would move an early one. */
private fun startOf(day: CalendarDay): NSDate? = momentOf(PickedTime(day, 0, 0))?.toDate()

/** The last minute of [day]. */
private fun endOf(day: CalendarDay): NSDate? = momentOf(PickedTime(day, LAST_HOUR, LAST_MINUTE))?.toDate()

private fun Instant.toDate(): NSDate = NSDate.dateWithTimeIntervalSince1970(epochSeconds.toDouble())

private fun NSDate.toMoment(): Instant = Instant.fromEpochSeconds(timeIntervalSince1970.toLong())
