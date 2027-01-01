/* Appealing a decision of the moderators (S1-E16-37). Unconfined runs each call at once. */
package tech.ghemotoc.android.decisions

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.android.settings.FakeAccount
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SentReport
import tech.ghemotoc.data.SessionRepository
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.decisions.AppealProblem
import tech.ghemotoc.ui.decisions.DecisionModel
import tech.ghemotoc.ui.decisions.ReportState
import tech.ghemotoc.ui.decisions.stateOf

private const val CAN_APPEAL = """[{"reference":"S-000041","action":"hide","can_challenge":true,"can_appeal":true}]"""
private const val APPEALED = """[{"reference":"S-000041","action":"hide","can_challenge":true,"can_appeal":false,
    "appeal":{"reference":"A-000003","status":"open"}}]"""

class DecisionModelTest {
    private val session = object : SessionRepository {
        override val signInState: Flow<SignInState> = MutableStateFlow(SignInState.SignedIn)
        override suspend fun signOut(): DataResult<Unit> = DataResult.Success(Unit)
    }
    private val account = FakeAccount().apply {
        answers["my_statements"] = CAN_APPEAL
        answers["submit_appeal"] = """{"reference":"A-000003"}"""
    }

    private fun model() =
        DecisionModel(CoroutineScope(Job() + Dispatchers.Unconfined), GhemotocBackend.forTesting(session, account), "S-000041")

    private fun decisionOn(model: DecisionModel) = (model.loader.state.value as ScreenState.Ready).value

    @Test
    fun aSentAppealClosesTheWindowAndShowsOnThePage() {
        val model = model()
        assertTrue(decisionOn(model).canAppeal)
        model.openAppeal()
        model.write("It was a joke between friends.")
        account.answers["my_statements"] = APPEALED
        model.send()
        assertFalse(model.appeal.value.isOpen)
        assertEquals("open", decisionOn(model).appeal?.status)
        assertFalse(decisionOn(model).canAppeal)
    }

    @Test
    fun anEmptyAppealIsNotSent() {
        val model = model()
        model.openAppeal()
        model.write("   ")
        model.send()
        assertEquals(AppealProblem.NoExplanation, model.appeal.value.problem)
        assertTrue(account.sent.isEmpty())
    }

    @Test
    fun aFailedAppealKeepsTheWords() {
        val model = model()
        model.openAppeal()
        model.write("It was a joke.")
        account.failures["submit_appeal"] = DataResult.Failure(DataProblem.TooMany, hint = "wait_minutes:12")
        model.send()
        assertEquals(AppealProblem.TooMany(12), model.appeal.value.problem)
        model.closeAppeal()
        model.openAppeal()
        assertEquals("It was a joke.", model.appeal.value.explanation)
    }

    @Test
    fun aReportWaitsUntilItsOutcomeIsKnown() {
        val report = SentReport("R-000031", "spam")
        assertEquals(ReportState.Waiting, stateOf(report))
        assertEquals(ReportState.NoAction, stateOf(report.copy(isDecided = true, outcome = "no_action")))
        assertEquals(ReportState.Waiting, stateOf(report.copy(isDecided = false, outcome = "removed")))
        assertEquals(ReportState.Waiting, stateOf(report.copy(isDecided = true, outcome = "added_later")))
    }
}
