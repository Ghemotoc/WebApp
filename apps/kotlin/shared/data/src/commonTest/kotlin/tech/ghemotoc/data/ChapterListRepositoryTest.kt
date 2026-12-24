/*
 * Tests what a chapter's menu sends and how each answer is read (S1-E16-14).
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.core.rules.CalendarDay
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull

/** Answers every call with [outcome], or fails without one, and remembers what was asked. */
private class ListAccount(private val outcome: String?) : DatabaseCalls {
    val asked = mutableListOf<Pair<String, JsonObject>>()

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        asked += name to requireNotNull(args)
        if (outcome == null) return DataResult.Failure(DataProblem.Offline)
        return DataResult.Success(DataJson.decodeFromString(result, """{"outcome":"$outcome"}"""))
    }
}

class ChapterListRepositoryTest {
    private suspend fun answerTo(outcome: String?) =
        ChapterListRepository(ListAccount(outcome)).carryOut("c4", ChapterChange.MoveLater)

    @Test
    fun eachChangeCallsItsOwnFunctionForTheChapter() = runTest {
        val account = ListAccount("ok")
        ChapterChange.entries.forEach { ChapterListRepository(account).carryOut("c4", it) }
        assertEquals(listOf("move_chapter", "move_chapter", "unpublish_chapter", "delete_chapter"), account.asked.map { it.first })
        assertEquals(setOf("c4"), account.asked.map { it.second.getValue("chapter_code").jsonPrimitive.content }.toSet())
        assertEquals(listOf("-1", "1"), account.asked.take(2).map { it.second.getValue("direction").jsonPrimitive.content })
    }

    @Test
    fun aChapterAtTheEndOfTheListNeedsNoMessage() = runTest {
        assertEquals(ChapterChangeAnswer.Done, answerTo("at_edge"))
    }

    @Test
    fun aListChangedOnAnotherDeviceIsToldApartFromAFailure() = runTest {
        assertEquals(ChapterChangeAnswer.OutOfDate, answerTo("not_found"))
        assertEquals(ChapterChangeAnswer.NotActive, answerTo("not_active"))
        assertEquals(ChapterChangeAnswer.Failed, answerTo("something new"))
        assertEquals(ChapterChangeAnswer.Failed, answerTo(null))
    }

    @Test
    fun aPickedDayKnowsItsWeekday() {
        assertEquals(4, weekdayOf(CalendarDay(2026, 12, 11)))
        assertEquals(0, weekdayOf(CalendarDay(2026, 12, 28)))
        assertNull(weekdayOf(CalendarDay(2026, 2, 30)))
    }
}
