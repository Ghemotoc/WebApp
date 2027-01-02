/*
 * The member's writing days, the words of the month and the streak (S1-E16-103; the website's
 * src/features/hub/api/writingDays.ts, NEWLOOK-3c).
 * Who calls it: the Writing days page and the Write tab in :shared:ui.
 * What it calls next: my_writing_days() and save_writing_habit(). The database counts the words and
 * holds every rule, also that nobody under 18 has a streak; nobody but the member reads any of it.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.serializer
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.core.database.MyWritingDaysRpc
import tech.ghemotoc.core.database.SaveWritingHabitRpc

/** The goals a writer can pick for a month, in words (board A10 of the website). */
val monthGoalChoices: List<Int> = listOf(5_000, 15_000, 50_000)

/** The most writing days a week can have. */
const val MOST_WRITING_DAYS: Int = 7

/** One day of the week. @property day such as "2027-01-02". @property hasWords new words were saved that day. */
@Serializable
data class WritingDay(val day: String, @SerialName("wrote") val hasWords: Boolean)

/** A run of weeks with enough writing days. @property isRunning false for the last one, which has ended. */
@Serializable
data class WritingStreak(val days: Int, @SerialName("is_running") val isRunning: Boolean)

/** The month so far. @property lastDay such as "2027-01-31". @property words the new words since its first day. */
@Serializable
data class WritingMonth(@SerialName("last_day") val lastDay: String, val words: Int)

/**
 * What the page shows.
 *
 * @property today the day the database counts by, in Romania's time.
 * @property isWeekShown false while the team has switched writing days off.
 * @property daysPerWeek the member's own target, or null for none.
 * @property canShowStreak true from 18 only.
 * @property week Monday to Sunday.
 * @property streak null when the member doesn't keep one.
 */
@Serializable
data class WritingDays(
    val today: String,
    @SerialName("is_week_shown") val isWeekShown: Boolean,
    @SerialName("days_per_week") val daysPerWeek: Int? = null,
    @SerialName("month_goal") val monthGoal: Int,
    @SerialName("can_show_streak") val canShowStreak: Boolean = false,
    @SerialName("shows_streak") val showsStreak: Boolean = false,
    val week: List<WritingDay>,
    val streak: WritingStreak? = null,
    val month: WritingMonth,
) {
    /** The days of this week with new words. */
    val daysWritten: Int get() = week.count { it.hasWords }

    /** The part of the month's goal that is written, 0 to 100; rounded down, so 100 means reached. */
    val monthPercent: Int get() = (month.words * 100L / monthGoal).coerceIn(0, 100).toInt()

    /** The days until the month closes, 0 on its last day. Both dates are of one month. */
    val daysLeft: Int get() = (dayOfMonth(month.lastDay) - dayOfMonth(today)).coerceAtLeast(0)
}

private fun dayOfMonth(date: String): Int = date.substringAfterLast('-').toIntOrNull() ?: 0

/** How one day of the week is drawn. */
enum class WritingDayState { Written, Today, Rest, Plain }

/**
 * A missed day is a rest day only while a streak runs; without one it is a plain day, because a
 * missed day costs nothing (the website's writingDayState()).
 */
fun WritingDays.stateOf(day: WritingDay): WritingDayState = when {
    day.hasWords -> WritingDayState.Written
    day.day == today -> WritingDayState.Today
    day.day < today && showsStreak && streak?.isRunning == true -> WritingDayState.Rest
    else -> WritingDayState.Plain
}

/** Reads the writing days and keeps the member's choices. */
class WritingDaysRepository(private val calls: DatabaseCalls) {
    /** This week, this month and the choices; refused for a visitor. */
    suspend fun now(): DataResult<WritingDays> = calls.call(MyWritingDaysRpc.NAME, null, WritingDays.serializer())

    /** Saves the three choices of [days] together; the database refuses a streak under 18. */
    suspend fun saveChoices(days: WritingDays): DataResult<Unit> {
        // The generated Args leave a null out, but here null means "no target" and the function has
        // no default for it, so this one sends its own JSON.
        val args = JsonObject(
            mapOf(
                "wanted_days_per_week" to (days.daysPerWeek?.let(::JsonPrimitive) ?: JsonNull),
                "wanted_month_goal" to JsonPrimitive(days.monthGoal),
                "wanted_shows_streak" to JsonPrimitive(days.showsStreak),
            ),
        )
        return calls.call(SaveWritingHabitRpc.NAME, args, Unit.serializer())
    }
}
