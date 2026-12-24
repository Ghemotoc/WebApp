/* The steps of Settings › Change email (S1-E16-22). Unconfined runs each call at once. */
package tech.ghemotoc.android.settings

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlin.time.Duration.Companion.minutes
import kotlin.time.Instant
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.android.signin.FakeAuth
import tech.ghemotoc.android.signin.refusedWith
import tech.ghemotoc.data.AuthAnswer
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SessionRepository
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.settings.ChangeEmailMessage
import tech.ghemotoc.ui.settings.ChangeEmailModel
import tech.ghemotoc.ui.settings.ChangeEmailStep

private const val NEW_ADDRESS = "lia@example.com"

class ChangeEmailModelTest {
    private val session = object : SessionRepository {
        override val signInState: Flow<SignInState> = MutableStateFlow(SignInState.SignedIn)
        override suspend fun signOut(): DataResult<Unit> = DataResult.Success(Unit)
    }
    private val auth = FakeAuth()
    private var time = Instant.parse("2026-12-23T12:00:00Z")

    private fun model() = ChangeEmailModel(
        CoroutineScope(Job() + Dispatchers.Unconfined),
        GhemotocBackend.forTesting(session, FakeAccount(), auth),
    ) { time }

    @Test
    fun theAddressChangesOnlyAfterBothCodes() {
        val model = model()
        model.changeAddress(NEW_ADDRESS)
        model.sendCodes()
        assertEquals(ChangeEmailStep.CurrentCode, model.state.value.step)
        model.changeCode("12 34 56 789")
        assertEquals("123456", model.state.value.code)
        model.submitCode()
        assertEquals(ChangeEmailStep.NewCode, model.state.value.step)
        assertFalse(model.state.value.isDone)
        model.changeCode("654321")
        model.submitCode()
        assertTrue(model.state.value.isDone)
        val codes = auth.made.filter { it.startsWith("confirm") }
        assertEquals(listOf("confirm lia.writes@example.com 123456", "confirm $NEW_ADDRESS 654321"), codes)
    }

    @Test
    fun anEmptyFieldAndAWrongCodeSayWhatToDo() {
        val model = model()
        model.sendCodes()
        assertEquals(ChangeEmailMessage.AddressMissing, model.state.value.message)
        model.changeAddress(NEW_ADDRESS)
        model.sendCodes()
        model.submitCode()
        assertEquals(ChangeEmailMessage.CodeMissing, model.state.value.message)
        auth.answer = refusedWith("otp_expired")
        model.changeCode("111111")
        model.submitCode()
        assertEquals(ChangeEmailMessage.WrongCode, model.state.value.message)
        assertEquals(ChangeEmailStep.CurrentCode, model.state.value.step)
    }

    @Test
    fun aChangeAskedForEarlierGoesOnAtItsCodes() {
        auth.pendingEmail = NEW_ADDRESS
        val state = model().state.value
        assertEquals(ChangeEmailStep.CurrentCode, state.step)
        assertEquals(NEW_ADDRESS, state.newAddress)
    }

    @Test
    fun newCodesWaitForTheirMoment() {
        val model = model()
        model.changeAddress(NEW_ADDRESS)
        model.sendCodes()
        val sentOnce = auth.made.size
        model.sendCodes()
        assertEquals(sentOnce, auth.made.size)
        time += 2.minutes
        auth.answer = AuthAnswer.Done
        model.sendCodes()
        assertEquals(sentOnce + 1, auth.made.size)
    }

    @Test
    fun noAddressOrCodeReachesACrashReport() {
        val model = model()
        model.changeAddress(NEW_ADDRESS)
        assertFalse(NEW_ADDRESS in model.state.value.toString())
    }
}
