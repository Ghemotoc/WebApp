/*
 * Checks the steps of Settings › Delete account (APPS-ME-2).
 * Who calls it: Gradle (:androidApp:testDebugUnitTest).
 */
package tech.ghemotoc.android.settings

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlin.time.Duration.Companion.hours
import kotlin.time.Instant
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.android.signin.FakeAuth
import tech.ghemotoc.android.signin.refusedWith
import tech.ghemotoc.data.AuthAnswer
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SIGN_IN_AGAIN_HINT
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SessionRepository
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.settings.DeleteAccountFacts
import tech.ghemotoc.ui.settings.DeleteAccountMessage
import tech.ghemotoc.ui.settings.DeleteAccountModel
import tech.ghemotoc.ui.settings.DeleteAccountStep

private const val REQUEST = "request_account_deletion"

class DeleteAccountModelTest {
    private val session = object : SessionRepository {
        override val signInState: Flow<SignInState> = MutableStateFlow(SignInState.SignedIn)
        override suspend fun signOut(): DataResult<Unit> = DataResult.Success(Unit)
    }
    private val account = FakeAccount()
    private val auth = FakeAuth()
    private var time = Instant.parse("2026-12-23T02:00:00Z")

    init {
        account.answers["sign_in_pause_until"] = "null"
        account.answers["record_sign_in_failure"] = "null"
        account.answers[REQUEST] = """{"delete_after":"2027-01-06T02:00:00Z"}"""
    }

    /** The page, with a log-in that [isFresh] or not. */
    private fun model(isFresh: Boolean): DeleteAccountModel {
        account.answers["my_account_deletion"] =
            """{"state":"open","signed_in_recently":$isFresh,"deletion_days":14}"""
        val backend = GhemotocBackend.forTesting(session, account, auth, tables = account)
        return DeleteAccountModel(CoroutineScope(Job() + Dispatchers.Unconfined), backend) { time }
    }

    @Test
    fun aFreshLogInGoesStraightToTheUsername() {
        val model = model(isFresh = true)
        assertEquals(ScreenState.Ready(DeleteAccountFacts("lia_writes", 14)), model.loader.state.value)
        assertEquals(DeleteAccountStep.Username, model.state.value.step)
    }

    @Test
    fun anOlderLogInAsksForThePasswordFirst() {
        val model = model(isFresh = false)
        assertEquals(DeleteAccountStep.Password, model.state.value.step)
        model.submitPassword()
        assertEquals(DeleteAccountMessage.PasswordMissing, model.state.value.message)
        model.changePassword("a password")
        model.submitPassword()
        assertEquals(DeleteAccountStep.Username, model.state.value.step)
        assertEquals("", model.state.value.password)
    }

    @Test
    fun aWrongPasswordStaysOnItsStep() {
        val model = model(isFresh = false)
        auth.answer = refusedWith("invalid_credentials")
        model.changePassword("x")
        model.submitPassword()
        assertEquals(DeleteAccountMessage.WrongPassword, model.state.value.message)
        assertEquals(DeleteAccountStep.Password, model.state.value.step)
        assertFalse(model.state.value.isBusy)
    }

    @Test
    fun anAccountWithoutAPasswordConfirmsWithACode() {
        val model = model(isFresh = false)
        model.sendCode()
        assertEquals(DeleteAccountStep.Code, model.state.value.step)
        model.changeCode("12 34")
        model.submitCode()
        assertEquals(DeleteAccountMessage.CodeMissing, model.state.value.message)
        model.changeCode("123456")
        model.submitCode()
        assertEquals(DeleteAccountStep.Username, model.state.value.step)
        assertEquals(listOf("send code", "code 123456"), auth.made)
    }

    @Test
    fun anExpiredCodeEmptiesTheBoxesAndANewOneCanBeSent() {
        val model = model(isFresh = false)
        model.sendCode()
        time += 2.hours
        auth.answer = refusedWith("otp_expired")
        model.changeCode("123456")
        model.submitCode()
        assertEquals(DeleteAccountMessage.ExpiredCode, model.state.value.message)
        assertEquals("", model.state.value.code)
        auth.answer = AuthAnswer.Done
        model.sendCode()
        assertEquals(listOf("send code", "code 123456", "send code"), auth.made)
    }

    @Test
    fun anotherEmailWaitsAMinute() {
        val model = model(isFresh = false)
        model.sendCode()
        model.sendCode()
        assertEquals(listOf("send code"), auth.made)
    }

    @Test
    fun onlyTheExactUsernameDeletes() {
        val model = model(isFresh = true)
        model.delete()
        assertEquals(DeleteAccountMessage.UsernameMissing, model.state.value.message)
        model.changeUsername("Lia_writes")
        model.delete()
        assertEquals(DeleteAccountMessage.WrongUsername, model.state.value.message)
        assertFalse(model.state.value.isDone)
        model.changeUsername(" lia_writes ")
        model.delete()
        assertTrue(model.state.value.isDone)
    }

    @Test
    fun aLogInThatWentStaleIsAskedForAgain() {
        val model = model(isFresh = true)
        account.failures[REQUEST] = DataResult.Failure(DataProblem.Refused, SIGN_IN_AGAIN_HINT)
        model.changeUsername("lia_writes")
        model.delete()
        assertEquals(DeleteAccountStep.Password, model.state.value.step)
        assertEquals(DeleteAccountMessage.LogInAgain, model.state.value.message)
    }

    @Test
    fun aDeletionThatDidNotWorkSaysSoAndKeepsTheName() {
        val model = model(isFresh = true)
        account.failures[REQUEST] = DataResult.Failure(DataProblem.Offline)
        model.changeUsername("lia_writes")
        model.delete()
        assertEquals(DeleteAccountMessage.CouldNotDelete, model.state.value.message)
        assertEquals("lia_writes", model.state.value.username)
    }

    @Test
    fun whatWasTypedNeverReachesALog() {
        val model = model(isFresh = false)
        model.changePassword("secret words")
        assertFalse("secret" in model.state.value.toString())
    }
}
