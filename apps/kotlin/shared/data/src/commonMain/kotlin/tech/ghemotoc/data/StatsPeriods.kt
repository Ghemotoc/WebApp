/*
 * The periods of Story stats and the Romanian days each one covers (S1-E16-38; the website's
 * src/features/story-stats/lib/statsPeriods.ts, boards D22 and D23).
 *
 * The totals are kept by Romanian date, so "today" is today in Bucharest, wherever the writer is.
 * Who calls it: the Story stats page in :shared:ui.
 * What it calls next: kotlinx-datetime. Tested in StatsPeriodsTest.
 */
package tech.ghemotoc.data

import kotlinx.datetime.DateTimeUnit
import kotlinx.datetime.LocalDate
import kotlinx.datetime.minus
import kotlinx.datetime.number
import tech.ghemotoc.core.rules.CalendarDay
import kotlin.time.Instant

/** The longest period story_stats() takes: ten years. */
private const val LONGEST_PERIOD_DAYS = 3650

/**
 * One period, in the order the list shows them.
 *
 * @property daysBack how many days before today it starts, or null for the writer's own two dates.
 * @property isForEveryWriter whether a writer without the premium numbers may pick it.
 */
enum class StatsPeriod(internal val daysBack: Int?, val isForEveryWriter: Boolean = false) {
    // Today counts, so seven days start six days ago.
    LastSevenDays(daysBack = 6),
    LastThirtyDays(daysBack = 29, isForEveryWriter = true),
    LastNinetyDays(daysBack = 89),
    LastTwelveMonths(daysBack = 364),
    SinceChapterOne(daysBack = LONGEST_PERIOD_DAYS, isForEveryWriter = true),
    TwoDates(daysBack = null),
}

/** The first and the last day the numbers cover. */
data class StatsDays(val first: CalendarDay, val last: CalendarDay)

/** Today in Romania. */
fun romanianToday(now: Instant): CalendarDay = dayOf(now, romania)

/**
 * The days a writer can pick for "Two dates": ten years back, up to today, which is as far as
 * story_stats() goes.
 */
fun statsDaysToPick(today: CalendarDay): DaysToPick = DaysToPick(daysBefore(today, LONGEST_PERIOD_DAYS), today)

/**
 * The days [period] covers.
 *
 * @param today today in Romania.
 * @param own the writer's two dates, used only for [StatsPeriod.TwoDates].
 * @return null when the first of the two dates is after the second.
 */
fun daysOfPeriod(period: StatsPeriod, today: CalendarDay, own: StatsDays): StatsDays? {
    if (period.daysBack != null) return StatsDays(daysBefore(today, period.daysBack), today)
    return own.takeIf { it.first.written() <= it.last.written() }
}

/** "2026-12-28", as the database and a file's name write a day. */
fun CalendarDay.written(): String = LocalDate(year, month, day).toString()

/** The day [days] days before [day]. */
private fun daysBefore(day: CalendarDay, days: Int): CalendarDay {
    val earlier = LocalDate(day.year, day.month, day.day).minus(days, DateTimeUnit.DAY)
    return CalendarDay(earlier.year, earlier.month.number, earlier.day)
}
