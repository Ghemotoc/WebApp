/* What Log in does with each answer (APPS-3f; boards H05 and H05c to H05h, H06). */
package tech.ghemotoc.android.signin

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import tech.ghemotoc.data.AuthAnswer
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.SignInRepository
import tech.ghemotoc.ui.signin.LogInFlow
import tech.ghemotoc.ui.signin.LogInMessage
import tech.ghemotoc.ui.signin.LogInState
import tech.ghemotoc.ui.signin.LogInStep
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlin.time.Duration.Companion.minutes
import kotlin.time.Duration.Companion.seconds
import kotlin.time.Instant

class LogInFlowTest {
    private var now = Instant.parse("2026-12-23T08:00:00Z")
    private val auth = FakeAuth()
    private val database = FakeDatabase(
        "sign_in_pause_until" to "null",
        "record_sign_in_failure" to "null",
        "clear_my_sign_in_failures" to NOTHING_BACK,
        "my_app_access" to "\"member\"",
    )
    private var ended = ""
    private val flow = LogInFlow(
        scope = CoroutineScope(Dispatchers.Unconfined),
        signIn = SignInRepository(auth, database),
        now = { now },
        onSignedIn = { ended = "signed in" },
        onNeedsToJoin = { ended = "needs to join" },
    )

    private val shown: LogInState get() = flow.state.value

    /** Types an address and a password. */
    private fun typeDetails() {
        flow.changeEmail("lia@example.com")
        flow.changePassword("a long passphrase")
    }

    /** Gets as far as the six boxes. */
    private fun askForCode() {
        flow.changeEmail("lia@example.com")
        flow.sendCode()
    }

    @Test
    fun aMemberLogsInAndNothingTypedStaysBehind() {
        typeDetails()
        flow.submitPassword()
        assertEquals("signed in", ended)
        assertEquals(LogInState(), shown)
    }

    @Test
    fun theAddressOfSomebodyWhoJustJoinedStandsThereAlready() {
        flow.startWith("lia@example.com")
        assertEquals("lia@example.com", shown.email)
        // What the person typed is never changed.
        flow.changeEmail("other@example.com")
        flow.startWith("lia@example.com")
        assertEquals("other@example.com", shown.email)
    }

    @Test
    fun anEmptyFieldIsNamedAndNothingIsSent() {
        flow.submitPassword()
        assertEquals(LogInMessage.EmailMissing, shown.message)
        flow.changeEmail("lia@example.com")
        assertNull(shown.message)
        flow.submitPassword()
        assertEquals(LogInMessage.PasswordMissing, shown.message)
        assertTrue(auth.made.isEmpty())
    }

    @Test
    fun pressingAgainWithTheSameProblemMovesTheFocusAgain() {
        flow.submitPassword()
        val firstRound = shown.messageRound
        flow.submitPassword()
        assertTrue(shown.messageRound > firstRound)
    }

    @Test
    fun wrongDetailsKeepWhatWasTyped() {
        auth.answer = refusedWith("invalid_credentials")
        typeDetails()
        flow.submitPassword()
        assertEquals(LogInMessage.WrongDetails, shown.message)
        assertEquals("lia@example.com", shown.email)
        assertFalse(shown.isBusy)
    }

    @Test
    fun aPauseSaysTheMinutesLeftRoundedUp() {
        auth.answer = refusedWith("invalid_credentials")
        database.answers["record_sign_in_failure"] = "\"2026-12-23T08:14:10Z\""
        typeDetails()
        flow.submitPassword()
        assertEquals(LogInStep.Paused, shown.step)
        assertEquals(15, shown.pausedMinutes)
        assertEquals("", shown.password)
        // Reset password is the way out, with the address already filled in.
        flow.openReset()
        assertEquals("lia@example.com", shown.email)
    }

    @Test
    fun theSixthDigitLogsInByItself() {
        askForCode()
        assertEquals(LogInStep.Code, shown.step)
        flow.changeCode("12 34 5")
        assertEquals("12345", shown.code)
        assertEquals("", ended)
        flow.changeCode("123456")
        assertEquals("signed in", ended)
        assertTrue("code 123456" in auth.made)
    }

    @Test
    fun aWrongCodeStaysAndIsNotTriedTwiceByItself() {
        askForCode()
        auth.answer = refusedWith("otp_expired")
        flow.changeCode("123456")
        assertEquals(LogInMessage.WrongCode, shown.message)
        assertEquals("123456", shown.code)
        flow.changeCode("12345")
        flow.changeCode("123456")
        assertEquals(1, auth.made.count { it == "code 123456" })
        flow.submitCode()
        assertEquals(2, auth.made.count { it == "code 123456" })
    }

    @Test
    fun anExpiredCodeEmptiesTheBoxesAndANewOneCanBeSentAtOnce() {
        askForCode()
        now += 61.minutes
        auth.answer = refusedWith("otp_expired")
        flow.changeCode("123456")
        assertEquals(LogInMessage.ExpiredCode, shown.message)
        assertEquals("", shown.code)
        assertNull(shown.canSendAgainAt)
        assertFalse("record_sign_in_failure" in database.names)
    }

    @Test
    fun anotherCodeWaitsAMinute() {
        askForCode()
        flow.sendCode()
        assertEquals(1, auth.made.count { it == "send code" })
        now += 60.seconds
        flow.sendCode()
        assertEquals(2, auth.made.count { it == "send code" })
    }

    @Test
    fun aResetLinkIsSentToTheAddressAlreadyTyped() {
        flow.changeEmail("lia@example.com")
        flow.openReset()
        flow.sendResetLink()
        assertEquals(LogInStep.ResetSent, shown.step)
        flow.backToForm()
        assertEquals(LogInState(email = "lia@example.com"), shown)
    }

    @Test
    fun aWebsiteOnlyAccountIsTurnedAwayAndSignedOut() {
        database.answers["my_app_access"] = "\"website_only\""
        typeDetails()
        flow.submitPassword()
        assertEquals(LogInMessage.WebsiteOnly, shown.message)
        assertEquals("sign out", auth.made.last())
        assertEquals("", ended)
    }

    @Test
    fun anAccountThatNeverFinishedJoiningIsAskedTheRest() {
        database.answers["my_app_access"] = "\"not_joined\""
        typeDetails()
        flow.submitPassword()
        assertEquals("needs to join", ended)
    }

    @Test
    fun noConnectionSaysSo() {
        auth.answer = AuthAnswer.Failed(DataProblem.Offline)
        typeDetails()
        flow.submitPassword()
        assertEquals(LogInMessage.Unreachable, shown.message)
    }

    @Test
    fun aLoggedStateHoldsNothingTyped() {
        typeDetails()
        assertFalse("lia" in shown.toString() || "passphrase" in shown.toString())
    }
}
