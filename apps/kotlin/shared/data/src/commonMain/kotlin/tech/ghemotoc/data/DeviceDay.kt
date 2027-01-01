/*
 * The calendar day and the time of day of a moment, by the device's own clock (APPS-ME-2, S1-E16-23),
 * and the days left until one the database names (S1-E16-31).
 * Who calls it: longDate() in the shared UI, which writes the day in words, the Inbox's chats and
 * the page of writing prompts.
 * What it calls next: kotlinx-datetime.
 */
package tech.ghemotoc.data

import kotlinx.datetime.LocalDate
import kotlinx.datetime.TimeZone
import kotlinx.datetime.daysUntil
import kotlinx.datetime.number
import kotlinx.datetime.toLocalDateTime
import tech.ghemotoc.core.rules.CalendarDay
import kotlin.time.Instant

/** The day [moment] falls on. @param zone the device's own, unless a test says otherwise. */
fun dayOf(moment: Instant, zone: TimeZone = TimeZone.currentSystemDefault()): CalendarDay {
    val day = moment.toLocalDateTime(zone).date
    return CalendarDay(day.year, day.month.number, day.day)
}

/** The day a text such as "2027-01-18" names, or null for any other text. */
fun dayNamed(text: String): CalendarDay? =
    LocalDate.Formats.ISO.parseOrNull(text)?.let { CalendarDay(it.year, it.month.number, it.day) }

/**
 * The whole days from today until [lastDay], 0 on the day itself and after it. Prompts and contests
 * run by the calendar of Romania wherever the reader is (S1-E11-15), as on the website.
 */
fun daysUntil(lastDay: CalendarDay, now: Instant): Int {
    val today = now.toLocalDateTime(romania).date
    return today.daysUntil(LocalDate(lastDay.year, lastDay.month, lastDay.day)).coerceAtLeast(0)
}

/** Where the platform's own calendar is kept. */
internal val romania = TimeZone.of("Europe/Bucharest")

/** Hours and minutes on this phone's clock, with 24 hours as on the website. @param zone the phone's own unless a test says so. */
fun clockTime(moment: Instant, zone: TimeZone = TimeZone.currentSystemDefault()): String {
    val time = moment.toLocalDateTime(zone)
    return "${twoDigits(time.hour)}:${twoDigits(time.minute)}"
}

private fun twoDigits(number: Int): String = number.toString().padStart(2, '0')
