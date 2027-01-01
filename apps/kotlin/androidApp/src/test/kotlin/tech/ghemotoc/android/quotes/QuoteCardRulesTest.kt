/*
 * The rules of a quote card without its window (S1-E16-39; the website's S1-E4-07).
 * Who calls it: the Android unit tests. What it calls next: ui/quotes/QuoteCards.kt.
 */
package tech.ghemotoc.android.quotes

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.runBlocking
import tech.ghemotoc.android.home.FakeHomeDatabase
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.ui.quotes.QuoteCardRepository
import tech.ghemotoc.ui.quotes.QuoteRefusal
import tech.ghemotoc.ui.quotes.needsQuotationMarks
import tech.ghemotoc.ui.quotes.quoteLength

private const val MAKE = "make_quote_card"
private const val STATE = "quote_card_state"

class QuoteCardRulesTest {
    private val database = FakeHomeDatabase()
    private val repository = QuoteCardRepository(database)

    @Test
    fun `an emoji counts as one character, as on the website`() {
        assertEquals(5, quoteLength("salt\uD83E\uDDC2"))
    }

    @Test
    fun `a passage that opens with speech gets no second pair of marks`() {
        assertTrue(needsQuotationMarks("Nobody told her."))
        assertFalse(needsQuotationMarks("“Sing,” said the salt."))
        assertFalse(needsQuotationMarks("„Cântă”, spuse sarea."))
        assertFalse(needsQuotationMarks(""))
    }

    @Test
    fun `each answer of the database is told apart`() = runBlocking {
        val expected = mapOf(
            "ok" to null,
            "already_made" to QuoteRefusal.ALREADY_MADE,
            "switched_off" to QuoteRefusal.SWITCHED_OFF,
            "not_found" to QuoteRefusal.NOT_FOUND,
        )
        expected.forEach { (outcome, refusal) ->
            database.answers[MAKE] = """{"outcome":"$outcome"}"""
            assertEquals(refusal, repository.record("salt", "c-1"), outcome)
        }
    }

    @Test
    fun `too many cards and no connection have their own reasons`() = runBlocking {
        database.problems[MAKE] = DataProblem.TooMany
        assertEquals(QuoteRefusal.TOO_MANY, repository.record("salt", "c-1"))
        database.problems[MAKE] = DataProblem.Offline
        assertEquals(QuoteRefusal.FAILED, repository.record("salt", "c-1"))
    }

    @Test
    fun `without an answer about earlier cards the reader may go on`() = runBlocking {
        database.problems[STATE] = DataProblem.Offline
        assertFalse(repository.isAlreadyMade("salt", "c-1"))
        database.problems.clear()
        database.answers[STATE] = """{"allowed":true,"already_made":true}"""
        assertTrue(repository.isAlreadyMade("salt", "c-1"))
        database.answers[MAKE] = """{"outcome":"ok"}"""
        assertNull(repository.record("salt", "c-1"))
    }
}
