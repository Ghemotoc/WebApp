/*
 * Minutes read in a chapter, for the reading days in Library (S1-E16-78).
 * Who calls it: the test run. What it calls next: ReadingMinutes with a clock that the test moves.
 */
package tech.ghemotoc.android.reader

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.time.Duration
import kotlin.time.Duration.Companion.minutes
import kotlin.time.Duration.Companion.seconds
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.testTimeSource
import tech.ghemotoc.android.story.FakeStoryDatabase
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.ui.reader.ReadingMinutes

@OptIn(ExperimentalCoroutinesApi::class)
class ReadingMinutesTest {
    private val database = FakeStoryDatabase().apply {
        answers["my_reading_habit"] = """{"target":20}"""
        answers["add_reading_minute"] = "1"
    }

    private val added: Int get() = database.askedNames.count { it == "add_reading_minute" }

    private fun TestScope.wait(time: Duration) {
        advanceTimeBy(time)
        runCurrent()
    }

    @Test
    fun `each minute of reading counts once, and nothing is sent before the first`() = runTest {
        val minutes = ReadingMinutes(database, testTimeSource)
        val counting = launch { minutes.count() }
        wait(59.seconds)
        assertEquals(emptyList(), database.askedNames)
        wait(1.seconds)
        assertEquals(1, added)
        minutes.touched()
        wait(1.minutes)
        assertEquals(2, added)
        counting.cancel()
    }

    @Test
    fun `a chapter left open stops counting after two minutes, and a touch starts it again`() = runTest {
        val minutes = ReadingMinutes(database, testTimeSource)
        val counting = launch { minutes.count() }
        wait(30.minutes)
        assertEquals(2, added)
        minutes.touched()
        wait(1.minutes)
        assertEquals(3, added)
        counting.cancel()
    }

    @Test
    fun `with reading days off no minute is sent, and the database is asked once`() = runTest {
        database.answers["my_reading_habit"] = "null"
        val counting = launch { ReadingMinutes(database, testTimeSource).count() }
        wait(5.minutes)
        assertEquals(listOf("my_reading_habit"), database.askedNames)
        assertEquals(true, counting.isCompleted)
    }

    @Test
    fun `without a connection the next minute tries again`() = runTest {
        database.problems["my_reading_habit"] = DataProblem.Offline
        val counting = launch { ReadingMinutes(database, testTimeSource).count() }
        wait(1.minutes)
        assertEquals(0, added)
        database.problems.clear()
        wait(1.minutes)
        assertEquals(1, added)
        counting.cancel()
    }
}
