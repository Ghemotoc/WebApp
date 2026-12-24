/*
 * The day and time a writer picks for a chapter, on the phone's own clock (S1-E16-14; the
 * website's src/lib/local-time.ts, "All of them in local time", Robert, 20 Nov 2026).
 * Who calls it: ChapterPublisher when a chapter is scheduled; the Publish screen for its first
 * values and its note about the hour the clocks skip.
 * What it calls next: kotlinx-datetime. weekdayOf() also names the day on the Publish window.
 */
package tech.ghemotoc.data

import kotlinx.datetime.DateTimeUnit
import kotlinx.datetime.LocalDate
import kotlinx.datetime.LocalDateTime
import kotlinx.datetime.LocalTime
import kotlinx.datetime.TimeZone
import kotlinx.datetime.isoDayNumber
import kotlinx.datetime.number
import kotlinx.datetime.plus
import kotlinx.datetime.toInstant
import kotlinx.datetime.toLocalDateTime
import tech.ghemotoc.core.rules.CalendarDay
import kotlin.time.Instant

/** The hour a new schedule starts with, as on the website. */
private const val FIRST_HOUR = 18

/** A day and a time as picked, which may name no real moment (30 February, 24:00). */
data class PickedTime(val day: CalendarDay, val hour: Int, val minute: Int)

/**
 * The moment [picked] means.
 *
 * On the night the clocks go back, the hour that happens twice is read as the first one. On the
 * night they go forward, a time in the skipped hour moves an hour on.
 *
 * @param zone the phone's own, unless a test says otherwise.
 * @return null when there is no such day or time.
 */
fun momentOf(picked: PickedTime, zone: TimeZone = TimeZone.currentSystemDefault()): Instant? =
    picked.onCalendar()?.toInstant(zone)

/**
 * The time a chapter really goes out when [picked] falls in the hour the clocks skip.
 *
 * @return that time, or null when the picked time exists, or names no real moment.
 */
fun timeAfterSkippedHour(picked: PickedTime, zone: TimeZone = TimeZone.currentSystemDefault()): PickedTime? {
    val landed = momentOf(picked, zone)?.let { pickedTimeOf(it, zone) }
    return landed.takeIf { it != picked }
}

/** [moment] as a day and a time on the phone's clock. */
fun pickedTimeOf(moment: Instant, zone: TimeZone = TimeZone.currentSystemDefault()): PickedTime {
    val local = moment.toLocalDateTime(zone)
    return PickedTime(dayOf(moment, zone), local.hour, local.minute)
}

/** What the day and time start with: tomorrow at 18:00. */
fun firstPickedTime(now: Instant, zone: TimeZone = TimeZone.currentSystemDefault()): PickedTime {
    val tomorrow = now.toLocalDateTime(zone).date.plus(1, DateTimeUnit.DAY)
    return PickedTime(CalendarDay(tomorrow.year, tomorrow.month.number, tomorrow.day), FIRST_HOUR, 0)
}

/** The days a chapter can be scheduled for. */
data class DaysToPick(val first: CalendarDay, val last: CalendarDay)

/** From today to a year from now, as schedule_chapter() allows. */
fun daysToPick(now: Instant, zone: TimeZone = TimeZone.currentSystemDefault()): DaysToPick {
    val today = now.toLocalDateTime(zone).date
    val inAYear = today.plus(1, DateTimeUnit.YEAR)
    return DaysToPick(CalendarDay(today.year, today.month.number, today.day), CalendarDay(inAYear.year, inAYear.month.number, inAYear.day))
}

/** Which day of the week [day] is: 0 for Monday to 6 for Sunday, or null for a day no calendar has. */
fun weekdayOf(day: CalendarDay): Int? =
    LocalDate.orNull(day.year, day.month, day.day)?.let { it.dayOfWeek.isoDayNumber - 1 }

/** The picked numbers as a calendar date and time, or null when the calendar has no such one. */
private fun PickedTime.onCalendar(): LocalDateTime? {
    val date = LocalDate.orNull(day.year, day.month, day.day) ?: return null
    val time = LocalTime.orNull(hour, minute) ?: return null
    return LocalDateTime(date, time)
}
