/*
 * Checks the periods of Story stats and the question sent for its numbers (S1-E16-38).
 * Who calls it: ./gradlew :shared:data:jvmTest.
 * What it calls next: daysOfPeriod() and StoryStatsRepository with prepared answers.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.core.api.StoryStats
import tech.ghemotoc.core.rules.CalendarDay
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlin.time.Instant

private val today = CalendarDay(2026, 12, 28)
private val onlyToday = StatsDays(today, today)

/** The days of [period], as the database gets them. */
private fun written(period: StatsPeriod, own: StatsDays = onlyToday): Pair<String, String>? =
    daysOfPeriod(period, today, own)?.let { it.first.written() to it.last.written() }

/** Numbers of a writer without the premium ones, one of them under five. */
private const val SOME_NUMBERS = """{"outcome":"ok","deep":false,"totals":{
    "reads":{"now":1034,"before":876,"change":18},"finished":{"now":null,"before":null,"change":null},
    "likes":{"now":93,"before":83,"change":12},"comments":{"now":114,"before":105,"change":9},
    "followers":{"now":148,"before":null,"change":null},"shares":{"now":18,"before":null,"change":null},
    "finishedPercent":41},"chapters":[],"readThrough":null,"countries":null,"editions":null,"hours":null,
    "sources":null,"saves":null}"""

class StoryStatsTest {
    @Test
    fun aPeriodEndsTodayAndCountsToday() {
        assertEquals("2026-12-22" to "2026-12-28", written(StatsPeriod.LastSevenDays))
        assertEquals("2026-11-29" to "2026-12-28", written(StatsPeriod.LastThirtyDays))
        assertEquals("2026-09-30" to "2026-12-28", written(StatsPeriod.LastNinetyDays))
        assertEquals("2025-12-29" to "2026-12-28", written(StatsPeriod.LastTwelveMonths))
        assertEquals("2016-12-30" to "2026-12-28", written(StatsPeriod.SinceChapterOne))
    }

    @Test
    fun todayIsTheDayInRomaniaWhereverTheWriterIs() {
        assertEquals(CalendarDay(2026, 12, 29), romanianToday(Instant.parse("2026-12-28T22:30:00Z")))
        assertEquals(today, romanianToday(Instant.parse("2026-12-28T21:30:00Z")))
    }

    @Test
    fun twoDatesNeedTheFirstNoLaterThanTheSecond() {
        val early = CalendarDay(2026, 9, 5)
        val late = CalendarDay(2026, 10, 1)
        assertEquals("2026-09-05" to "2026-10-01", written(StatsPeriod.TwoDates, StatsDays(early, late)))
        assertEquals("2026-09-05" to "2026-09-05", written(StatsPeriod.TwoDates, StatsDays(early, early)))
        assertNull(written(StatsPeriod.TwoDates, StatsDays(late, early)))
    }

    @Test
    fun everyWriterHasTwoPeriodsAndPremiumTheRest() {
        val forEveryone = StatsPeriod.entries.filter { it.isForEveryWriter }
        assertEquals(listOf(StatsPeriod.LastThirtyDays, StatsPeriod.SinceChapterOne), forEveryone)
    }

    @Test
    fun everyStoryIsSentAsNullAndNotLeftOut() = runTest {
        val calls = FakeDatabaseCalls(SOME_NUMBERS)
        StoryStatsRepository(calls).numbers(storySlug = null, StatsDays(CalendarDay(2026, 9, 5), today))
        val sent = calls.sentArgs.single()
        assertEquals(listOf("story_stats"), calls.names)
        assertEquals(setOf("story_slug", "first_day", "last_day"), sent?.keys)
        assertEquals(JsonNull, sent?.get("story_slug"))
        assertEquals(JsonPrimitive("2026-09-05"), sent?.get("first_day"))
    }

    @Test
    fun aNumberUnderFiveArrivesAsNothingAndNotAsZero() = runTest {
        val answer = StoryStatsRepository(FakeDatabaseCalls(SOME_NUMBERS)).numbers("lamp", StatsDays(today, today))
        val numbers = assertIs<DataResult.Success<StoryStats?>>(answer).value
        assertEquals(1034, numbers?.totals?.reads?.now)
        assertNull(numbers?.totals?.finished?.now)
    }

    @Test
    fun aStoryOfSomeoneElseHasNoNumbers() = runTest {
        val calls = FakeDatabaseCalls("""{"outcome":"not_found"}""")
        assertEquals(DataResult.Success(null), StoryStatsRepository(calls).numbers("lamp", StatsDays(today, today)))
    }
}
