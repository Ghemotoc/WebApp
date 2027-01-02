/* Answering a moderator's question about a report (S1-E16-97). Unconfined runs each call at once. */
package tech.ghemotoc.android.decisions

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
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
import tech.ghemotoc.data.SessionRepository
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.decisions.AnswerProblem
import tech.ghemotoc.ui.decisions.ReportQuestionModel

private fun question(number: Int) =
    """{"request_id":"q$number","report_reference":"R-00003$number","reason":"spam","question":"Where is it?","asked_at":"2027-01-02T08:00:00Z"}"""

class ReportQuestionModelTest {
    private val session = object : SessionRepository {
        override val signInState: Flow<SignInState> = MutableStateFlow(SignInState.SignedIn)
        override suspend fun signOut(): DataResult<Unit> = DataResult.Success(Unit)
    }
    private val account = FakeAccount().apply {
        answers["my_report_detail_requests"] = "[${question(1)},${question(2)}]"
    }
    private val model = ReportQuestionModel(CoroutineScope(Job() + Dispatchers.Unconfined), GhemotocBackend.forTesting(session, account))

    private fun waiting() = (model.loader.state.value as ScreenState.Ready).value.map { it.id }

    private fun openFirst() = model.open((model.loader.state.value as ScreenState.Ready).value.first())

    @Test
    fun `an answered question leaves the list and the window closes`() {
        openFirst()
        model.write("  In the second comment. ")
        account.answers["my_report_detail_requests"] = "[${question(2)}]"
        model.send()
        assertEquals(listOf("answer_report_detail_request In the second comment."), account.sent)
        assertEquals(listOf("q2"), waiting())
        assertNull(model.answer.value.question)
        assertTrue(model.answer.value.hasAnswered)
    }

    @Test
    fun `an empty answer is not sent`() {
        openFirst()
        model.write("   ")
        model.send()
        assertEquals(AnswerProblem.Missing, model.answer.value.problem)
        assertTrue(account.sent.isEmpty())
    }

    @Test
    fun `an answer that did not arrive keeps its words, also after the window closed`() {
        openFirst()
        model.write("In the second comment.")
        account.failures["answer_report_detail_request"] = DataResult.Failure(DataProblem.Offline)
        model.send()
        assertEquals(AnswerProblem.NotSent, model.answer.value.problem)
        model.close()
        model.open((model.loader.state.value as ScreenState.Ready).value.last())
        assertEquals("", model.answer.value.text)
        openFirst()
        assertEquals("In the second comment.", model.answer.value.text)
        assertEquals(listOf("q1", "q2"), waiting())
    }
}
