/* Answering "Was it you?" on Data requests (S1-E16-100). Unconfined runs each call at once. */
package tech.ghemotoc.android.settings

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SessionRepository
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.settings.DataRequestModel
import tech.ghemotoc.ui.settings.DataRequestProblem

private fun request(identity: String) =
    """[{"reference":"D-000012","request_type":"copy","channel":"email","received_on":"2026-12-27","deadline":"2027-01-27",""" +
        """"extension_reason":null,"identity":"$identity","state":"open","files":[]}]"""

class DataRequestModelTest {
    private val session = object : SessionRepository {
        override val signInState: Flow<SignInState> = MutableStateFlow(SignInState.SignedIn)
        override suspend fun signOut(): DataResult<Unit> = DataResult.Success(Unit)
    }
    private val account = FakeAccount().apply {
        answers["my_data_requests"] = request("asked")
        answers["answer_data_request"] = "\"confirmed\""
    }
    private val model = DataRequestModel(CoroutineScope(Job() + Dispatchers.Unconfined), GhemotocBackend.forTesting(session, account))

    private fun shown() = (model.loader.state.value as ScreenState.Ready).value.single()

    @Test
    fun `after a yes the question is gone and the page says so`() {
        val asked = shown()
        account.answers["my_data_requests"] = request("confirmed")
        model.answer(asked, isMine = true)
        assertEquals(listOf("answer_data_request true"), account.sent)
        assertTrue(shown().isConfirmed)
        assertNull(model.step.value.problem)
    }

    @Test
    fun `an answer that did not arrive keeps the question`() {
        account.failures["answer_data_request"] = DataResult.Failure(DataProblem.Offline)
        model.answer(shown(), isMine = false)
        assertEquals(DataRequestProblem.NotSaved, model.step.value.problem)
        assertFalse(model.step.value.isSending)
        assertTrue(shown().asksWhoSentIt)
    }

    @Test
    fun `a request nobody waits for any more says so and is read again`() {
        val asked = shown()
        account.failures["answer_data_request"] = DataResult.Failure(DataProblem.ServerError, hint = "not_waiting")
        account.answers["my_data_requests"] = request("not_asked")
        model.answer(asked, isMine = true)
        assertEquals(DataRequestProblem.NoLongerWaits, model.step.value.problem)
        assertFalse(shown().asksWhoSentIt)
    }
}
