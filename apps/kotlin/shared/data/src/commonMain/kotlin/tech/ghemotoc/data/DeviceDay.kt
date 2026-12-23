/*
 * The calendar day of a moment, by the device's own clock (APPS-ME-2).
 * Who calls it: longDate() in the shared UI, which writes the day in words.
 * What it calls next: kotlinx-datetime.
 */
package tech.ghemotoc.data

import kotlinx.datetime.TimeZone
import kotlinx.datetime.number
import kotlinx.datetime.toLocalDateTime
import tech.ghemotoc.core.rules.CalendarDay
import kotlin.time.Instant

/** The day [moment] falls on. @param zone the device's own, unless a test says otherwise. */
fun dayOf(moment: Instant, zone: TimeZone = TimeZone.currentSystemDefault()): CalendarDay {
    val day = moment.toLocalDateTime(zone).date
    return CalendarDay(day.year, day.month.number, day.day)
}
