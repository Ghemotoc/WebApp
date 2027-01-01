/* Decisions about the member, the reports they sent and appeals (S1-E16-37). */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.jsonPrimitive

private const val DECISIONS = """[{"reference":"S-000041","action":"hide","item_type":"comment","item_summary":"A comment",
    "facts":null,"ground":"terms","ground_key":"insults","automated_detection":false,"automated_decision":false,
    "machine_translated":true,"kept_text_at":null,"kept_text_words":null,"restriction_ends_at":null,"ban_can_end":false,
    "appeal_until":"2027-06-20T10:00:00Z","can_challenge":true,"can_appeal":false,
    "appeal":{"reference":"A-000003","status":"open","created_at":"2026-12-21T10:00:00Z","decided_at":null,"message":null},
    "issued_at":"2026-12-20T10:00:00Z","case_reference":"C-000009"},
    {"reference":"S-000042","action":"something_new"}]"""

class StatementRepositoryTest {
    @Test
    fun aDecisionIsReadWithItsAppeal() = runTest {
        val read = StatementRepository(FakeDatabaseCalls(DECISIONS)).decision("S-000041")
        val decision = assertIs<DataResult.Success<Decision>>(read).value
        assertEquals("insults", decision.groundKey)
        assertTrue(decision.wasTranslated)
        assertTrue(decision.isWithinAppealTime)
        assertFalse(decision.canAppeal)
        assertEquals("open", decision.appeal?.status)
    }

    @Test
    fun aKindOfDecisionAddedLaterStillOpens() = runTest {
        val read = StatementRepository(FakeDatabaseCalls(DECISIONS)).decision("S-000042")
        val decision = assertIs<DataResult.Success<Decision>>(read).value
        assertEquals("something_new", decision.action)
        assertNull(decision.appeal)
    }

    @Test
    fun aDecisionOnAnotherAccountIsNotFound() = runTest {
        val read = StatementRepository(FakeDatabaseCalls(DECISIONS)).decision("S-999999")
        assertEquals(DataProblem.NotFound, assertIs<DataResult.Failure>(read).problem)
    }

    @Test
    fun bothListsAreReadForThePage() = runTest {
        val calls = FakeDatabaseCalls("[]")
        assertEquals(DataResult.Success(ReportsAndDecisions(emptyList(), emptyList())), StatementRepository(calls).reportsAndDecisions())
        assertEquals(setOf("my_statements", "my_reports"), calls.names.toSet())
        val broken = StatementRepository(FakeDatabaseCalls(problem = DataProblem.Offline)).reportsAndDecisions()
        assertEquals(DataProblem.Offline, assertIs<DataResult.Failure>(broken).problem)
    }

    @Test
    fun anAppealIsSentWithoutTheSpacesAroundIt() = runTest {
        val calls = FakeDatabaseCalls("""{"reference":"A-000004"}""")
        assertEquals(DataResult.Success("A-000004"), StatementRepository(calls).appeal("S-000041", "  It was a joke. "))
        val sent = calls.sentArgs.single()
        assertEquals("It was a joke.", sent?.get("explanation")?.jsonPrimitive?.content)
        assertEquals("S-000041", sent?.get("statement_reference")?.jsonPrimitive?.content)
    }
}
