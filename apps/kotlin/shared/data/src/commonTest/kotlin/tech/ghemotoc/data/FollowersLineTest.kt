/*
 * Checks the question for the followers over time and how its answer is read (S1-E16-108).
 * Who calls it: ./gradlew :shared:data:jvmTest.
 * What it calls next: StoryStatsRepository.followers() with a prepared answer.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.core.rules.CalendarDay
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs

private const val ANSWER = """{"points":[{"starts_on":"2026-12-01","total":null,"gained":null},
    {"starts_on":"2027-01-01","total":12,"gained":0}]}"""

class FollowersLineTest {
    @Test
    fun theDatabaseIsAskedForOneOfItsFourTimes() = runTest {
        FollowersRange.entries.zip(listOf(7, 30, 90, 365)).forEach { (range, days) ->
            val calls = FakeDatabaseCalls(ANSWER)
            StoryStatsRepository(calls).followers(range)
            assertEquals(listOf("writer_followers_line"), calls.names)
            assertEquals(JsonPrimitive(days), calls.sentArgs.single()?.get("range_days"))
        }
    }

    @Test
    fun aSmallNumberStaysFewerThanFiveAndZeroStaysZero() = runTest {
        val answer = assertIs<DataResult.Success<List<FollowersPoint>>>(StoryStatsRepository(FakeDatabaseCalls(ANSWER)).followers(FollowersRange.Year))
        assertEquals(listOf(null, 12), answer.value.map { it.total })
        assertEquals(listOf(null, 0), answer.value.map { it.gained })
        assertEquals(CalendarDay(2026, 12, 1), answer.value.first().day)
    }
}
