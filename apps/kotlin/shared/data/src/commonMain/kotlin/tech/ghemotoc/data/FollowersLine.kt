/*
 * How many followers the writer had at the end of each day, week or month (S1-E16-108; the website's
 * src/features/writing/api/followersLine.ts, CALM-7b).
 * Who calls it: StoryStatsRepository reads it and "Followers over time" on Story stats shows it.
 * What it calls next: kotlinx-datetime. Tested in FollowersLineTest.
 */
package tech.ghemotoc.data

import kotlinx.datetime.LocalDate
import kotlinx.datetime.number
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import tech.ghemotoc.core.rules.CalendarDay

/** What one point stands for. */
enum class FollowersStep { Day, Week, Month }

/** How far back the line goes. @property days what the database is asked for; it knows only these four. */
enum class FollowersRange(val days: Int, val step: FollowersStep) {
    Week(days = 7, FollowersStep.Day),
    Month(days = 30, FollowersStep.Day),
    Quarter(days = 90, FollowersStep.Week),
    Year(days = 365, FollowersStep.Month),
}

/**
 * One point.
 *
 * @property startsOn the first day of its day, week or month in Romania, such as "2027-01-02".
 * @property total the followers at the end of it, or null for "fewer than 5".
 * @property gained who followed inside it, or null for "fewer than 5".
 */
@Serializable
data class FollowersPoint(
    @SerialName("starts_on") val startsOn: String,
    val total: Int? = null,
    val gained: Int? = null,
) {
    /** The same first day, for the words of the page. */
    val day: CalendarDay get() = LocalDate.parse(startsOn).let { CalendarDay(it.year, it.month.number, it.day) }
}

/** What the database answers, oldest first. */
@Serializable
internal data class FollowersAnswer(val points: List<FollowersPoint> = emptyList())
