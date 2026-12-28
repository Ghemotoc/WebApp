/* The date of birth that is missing, and the yes to new terms (S1-E16-37). Unconfined runs each call at once. */
package tech.ghemotoc.android.finishaccount

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlin.time.Instant
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.android.settings.FakeAccount
import tech.ghemotoc.data.BirthDateRefusal
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SessionRepository
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.finishaccount.FinishAccountModel
import tech.ghemotoc.ui.signin.JoinField
import tech.ghemotoc.ui.signin.JoinProblem
import tech.ghemotoc.ui.terms.RefusalReason
import tech.ghemotoc.ui.terms.TermsFlow

private const val BOTH = """{"needs_birth_date":true,"needs_email":true,"email":"lia@example.com"}"""
private const val ONLY_DATE = """{"needs_birth_date":true,"needs_email":false}"""
private const val ONLY_EMAIL = """{"needs_birth_date":false,"needs_email":true,"email":"lia@example.com"}"""

class FinishAccountModelTest {
    private val session = object : SessionRepository {
        override val signInState: Flow<SignInState> = MutableStateFlow(SignInState.SignedIn)
        override suspend fun signOut(): DataResult<Unit> = DataResult.Success(Unit)
    }
    private val account = FakeAccount().apply { answers["set_my_birth_date"] = "\"active\"" }
    private val backend = GhemotocBackend.forTesting(session, account)
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)

    private fun model(owed: String): FinishAccountModel {
        account.answers["my_finish_account"] = owed
        return FinishAccountModel(scope, backend) { Instant.parse("2026-12-28T11:00:00Z") }
    }

    private fun FinishAccountModel.type(day: String, month: String, year: String) {
        change(JoinField.Day, day)
        change(JoinField.Month, month)
        change(JoinField.Year, year)
    }

    @Test
    fun aSavedDateClosesThePageWhenNothingElseIsMissing() {
        val model = model(ONLY_DATE)
        model.type("7", "3", "1990")
        model.save()
        assertTrue(model.state.value.isDone)
    }

    @Test
    fun thePageStaysForTheEmailAfterTheDate() {
        val model = model(BOTH)
        model.type("7", "3", "1990")
        account.answers["my_finish_account"] = ONLY_EMAIL
        model.save()
        assertFalse(model.state.value.isDone)
        assertTrue(model.state.value.hasSavedDate)
        assertEquals(false, model.loader.content?.needsBirthDate)
    }

    @Test
    fun anEmptyDateIsNotSent() {
        val model = model(ONLY_DATE)
        model.save()
        assertEquals(JoinProblem.BirthDateMissing, model.state.value.problems.values.first())
        assertEquals(1, model.state.value.problemRound)
        assertFalse(model.state.value.isDone)
    }

    @Test
    fun anotherYearThanAtJoiningIsToldAndTheDateStays() {
        val model = model(ONLY_DATE)
        account.failures["set_my_birth_date"] = DataResult.Failure(DataProblem.Refused, hint = "birth_year_fixed")
        model.type("7", "3", "1991")
        model.save()
        assertEquals(BirthDateRefusal.OtherYear, model.state.value.refusal)
        assertFalse(model.state.value.isDone)
    }

    @Test
    fun newTermsOpenAfterARefusalAndTheYesOnlyClosesTheWindow() {
        account.answers["my_legal_documents_to_accept"] = """[{"document_slug":"terms","version_label":"1.7"}]"""
        account.answers["accept_current_legal_versions"] = "1"
        val flow = TermsFlow(scope, backend.legalUpdates, "en")
        assertNull(flow.state.value.reason)
        flow.askWhy()
        assertEquals("terms", flow.state.value.waiting.single().slug)
        flow.accept(flow.state.value.waiting)
        assertTrue(flow.state.value.waiting.isEmpty())
        // The screen still knows that this refusal was no fault of the text, so it shows no error.
        assertEquals(RefusalReason.NewTerms, flow.state.value.reason)
    }

    @Test
    fun aRefusalForAnotherReasonIsLeftToTheScreen() {
        account.answers["my_legal_documents_to_accept"] = "[]"
        val flow = TermsFlow(scope, backend.legalUpdates, "en")
        flow.askWhy()
        assertEquals(RefusalReason.Other, flow.state.value.reason)
        flow.startOver()
        assertNull(flow.state.value.reason)
    }

    @Test
    fun aClosedWindowOpensAgainOnlyWithTheNextTry() {
        account.answers["my_legal_documents_to_accept"] = """[{"document_slug":"terms"}]"""
        val flow = TermsFlow(scope, backend.legalUpdates, "en")
        flow.askWhy()
        flow.close()
        flow.askWhy()
        assertTrue(flow.state.value.waiting.isEmpty())
        flow.startOver()
        flow.askWhy()
        assertEquals(1, flow.state.value.waiting.size)
    }

    @Test
    fun aYesThatIsNotSavedKeepsTheWindowOpen() {
        account.answers["my_legal_documents_to_accept"] = """[{"document_slug":"terms"}]"""
        account.failures["accept_current_legal_versions"] = DataResult.Failure(DataProblem.Offline)
        val flow = TermsFlow(scope, backend.legalUpdates, "en")
        flow.askWhy()
        flow.accept(flow.state.value.waiting) { error("nothing may be sent") }
        assertTrue(flow.state.value.hasFailed)
        assertEquals(1, flow.state.value.waiting.size)
    }
}
