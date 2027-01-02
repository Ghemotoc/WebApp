/*
 * Checks how a writing week is read and what is sent for the choices (S1-E16-103).
 * Who calls it: ./gradlew :shared:data:jvmTest.
 * What it calls next: WritingDaysRepository with prepared answers.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonPrimitive
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull

/** Thursday 24 December: words on Monday, Wednesday and today. */
private const val THURSDAY = """{"today":"2026-12-24","is_week_shown":true,"are_milestones_shown":true,"days_per_week":null,
    "month_goal":15000,"can_show_streak":true,"shows_streak":true,"week":[
    {"day":"2026-12-21","wrote":true},{"day":"2026-12-22","wrote":false},{"day":"2026-12-23","wrote":true},
    {"day":"2026-12-24","wrote":true},{"day":"2026-12-25","wrote":false},{"day":"2026-12-26","wrote":false},
    {"day":"2026-12-27","wrote":false}],"streak":{"days":18,"is_running":true},
    "month":{"start":"2026-12-01","last_day":"2026-12-31","words":14999,"goal":15000},"milestones":null}"""

class WritingDaysTest {
    private val calls = FakeDatabaseCalls(THURSDAY)
    private val repository = WritingDaysRepository(calls)

    private suspend fun thursday(): WritingDays = assertIs<DataResult.Success<WritingDays>>(repository.now()).value

    @Test
    fun theWeekAndTheMonthAreCountedLikeOnTheWebsite() = runTest {
        val days = thursday()
        assertEquals(3, days.daysWritten)
        assertNull(days.daysPerWeek)
        assertEquals(99, days.monthPercent, "the goal isn't reached one word before it")
        assertEquals(7, days.daysLeft)
        assertEquals(0, days.copy(today = "2026-12-31").daysLeft)
        assertEquals(100, days.copy(month = days.month.copy(words = 2_000_000_000)).monthPercent)
    }

    @Test
    fun aMissedDayIsARestDayOnlyWhileAStreakRuns() = runTest {
        val days = thursday()
        val (monday, tuesday) = days.week
        assertEquals(WritingDayState.Written, days.stateOf(monday))
        assertEquals(WritingDayState.Rest, days.stateOf(tuesday))
        assertEquals(WritingDayState.Plain, days.stateOf(days.week.last()), "a day to come is no rest day")
        assertEquals(WritingDayState.Plain, days.copy(streak = WritingStreak(18, isRunning = false)).stateOf(tuesday))
        assertEquals(WritingDayState.Plain, days.copy(streak = null).stateOf(tuesday))
        assertEquals(WritingDayState.Today, days.copy(today = "2026-12-22").stateOf(tuesday))
    }

    @Test
    fun noTargetIsSentAsNullAndNotLeftOut() = runTest {
        repository.saveChoices(thursday().copy(daysPerWeek = null, monthGoal = 50_000))
        val sent = calls.sentArgs.last()
        assertEquals("save_writing_habit", calls.names.last())
        assertEquals(JsonNull, sent?.get("wanted_days_per_week"))
        assertEquals(JsonPrimitive(50_000), sent?.get("wanted_month_goal"))
        assertEquals(JsonPrimitive(true), sent?.get("wanted_shows_streak"))
    }
}
