/*
 * Tests how two items with the same name are put together when a book joins a series (S1-E16-28),
 * with the website's own cases (seriesJoin.test.ts).
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals

class SeriesJoinTest {
    private val marin = JoinPair(
        JoinKind.CHARACTER,
        bookItem = JoinSide("b", "Marin", role = "minor", sheet = mapOf("voice" to "Low", "origin" to "Iași", "arc" to " ")),
        seriesItem = JoinSide("s", "Marin", role = "protagonist", sheet = mapOf("voice" to "Hoarse", "summary" to "The caretaker")),
    )

    @Test
    fun linesFollowTheSheetAndLeaveOutTheEmptyOnes() {
        assertEquals(listOf("role", "sheet.summary", "sheet.origin", "sheet.voice"), linesOf(marin).map { it.key })
        assertEquals(listOf("role", "sheet.voice"), linesOf(marin).filter { it.differs }.map { it.key })
    }

    @Test
    fun mergeTakesThePickedLinesAndThoseOnlyTheBookHas() {
        assertEquals(listOf("sheet.origin", "sheet.voice"), mergePicks(linesOf(marin), setOf("sheet.voice")))
    }

    @Test
    fun anEntryHasItsTextAndItsTags() {
        val lift = JoinPair(JoinKind.ENTRY, JoinSide("b", "The lift", body = "Iron.", tags = listOf("a", "b")), JoinSide("s", "The lift", body = "Wood."))
        assertEquals(listOf(JoinLine("body", "Wood.", "Iron."), JoinLine("tags", "", "a, b")), linesOf(lift))
    }

    @Test
    fun aNoteStaysWithItsBookAndTheRestMoves() {
        val moving = listOf(JoinKind.CHARACTER, JoinKind.ENTRY, JoinKind.IDEA).map { startingAnswer(JoinItem(it, "1", "x")).isMoving }
        assertEquals(listOf(true, true, false), moving)
    }
}
