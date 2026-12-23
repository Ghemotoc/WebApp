/*
 * The calendar day and the time of day of a moment, by the device's own clock (APPS-ME-2, S1-E16-23).
 * Who calls it: longDate() in the shared UI, which writes the day in words, and the Inbox's chats.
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

/** Hours and minutes on this phone's clock, with 24 hours as on the website. @param zone the phone's own unless a test says so. */
fun clockTime(moment: Instant, zone: TimeZone = TimeZone.currentSystemDefault()): String {
    val time = moment.toLocalDateTime(zone)
    return "${twoDigits(time.hour)}:${twoDigits(time.minute)}"
}

private fun twoDigits(number: Int): String = number.toString().padStart(2, '0')
