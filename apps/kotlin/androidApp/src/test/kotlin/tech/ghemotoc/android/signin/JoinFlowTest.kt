/* What Join free checks before sending, and what it does with each answer (APPS-3f; board H01). */
package tech.ghemotoc.android.signin

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import tech.ghemotoc.android.pictures.FixedSession
import tech.ghemotoc.core.rules.AgeRule
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.JoinRules
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignUpConnection
import tech.ghemotoc.data.SignUpRepository
import tech.ghemotoc.data.UsernameAnswer
import tech.ghemotoc.ui.signin.JoinField
import tech.ghemotoc.ui.signin.JoinFlow
import tech.ghemotoc.ui.signin.JoinForm
import tech.ghemotoc.ui.signin.JoinMessage
import tech.ghemotoc.ui.signin.JoinProblem
import tech.ghemotoc.ui.signin.JoinState
import tech.ghemotoc.ui.signin.JoinStep
import tech.ghemotoc.ui.signin.UsernameCheck
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlin.time.Duration.Companion.seconds
import kotlin.time.Instant

class JoinFlowTest {
    private var now = Instant.parse("2026-12-23T08:00:00Z")
    private val auth = FakeAuth()
    private val database = FakeDatabase(
        "check_handle" to "\"ok\"",
        "email_domain_allowed" to "true",
        "cancel_social_sign_up" to NOTHING_BACK,
        "finish_social_sign_up" to """{"outcome":"ok"}""",
    )
    private var isFinished = false
    private val waitingLink = GhemotocBackend.forTesting(FixedSession(isSignedIn = false), database).waitingLink

    /** Romania: from 13, with a parent's consent below 16. */
    private val rules = JoinRules(
        termsVersionId = "terms-1",
        privacyVersionId = "privacy-1",
        country = "RO",
        ageRule = AgeRule("1", "RO", "", minimumAge = 13, parentalConsentBelow = 16, signupBlockedBelow = null),
        isAdultsOnly = false,
        needsAgeCheck = false,
        isAgeCheckLive = false,
    )

    /** A flow whose rules read as [answer]. */
    private fun flowWith(
        answer: DataResult<JoinRules> = DataResult.Success(rules),
        isFinishing: Boolean = false,
    ) = joinPage(answer, isFinishing).apply { openEmailForm() }

    /** The page as it opens, at the ways to join. */
    private fun joinPage(
        answer: DataResult<JoinRules> = DataResult.Success(rules),
        isFinishing: Boolean = false,
    ) = JoinFlow(
        scope = CoroutineScope(Dispatchers.Unconfined),
        signUp = SignUpRepository(auth, database, { SignUpConnection(country = "RO") }, { null }),
        readRules = { answer },
        language = "ro",
        now = { now },
        isFinishing = isFinishing,
        waitingLink = waitingLink,
        onFinished = { isFinished = true },
    )

    private val JoinFlow.shown: JoinState get() = state.value

    /** Fills every field in, born in [year]. */
    private fun JoinFlow.fill(year: String = "1997") {
        change(JoinField.Email, "lia@example.com")
        change(JoinField.Password, "a long passphrase")
        change(JoinField.Username, "lia.writes")
        change(JoinField.Day, "16")
        change(JoinField.Month, "8")
        change(JoinField.Year, year)
    }

    @Test
    fun joiningSendsALinkAndForgetsThePassword() {
        val flow = flowWith()
        flow.fill()
        flow.submit()
        assertEquals(JoinStep.EmailSent("lia@example.com"), flow.shown.step)
        assertEquals(JoinForm(), flow.shown.form)
        assertTrue("sign up" in auth.made)
    }

    @Test
    fun thePhoneRemembersWhereTheLinkWentUntilTheEmailChanges() {
        val flow = flowWith()
        flow.fill()
        assertNull(waitingLink.link.value)
        flow.submit()
        assertEquals("l•••@example.com", waitingLink.link.value?.hiddenAddress)
        flow.changeEmail()
        assertNull(waitingLink.link.value)
    }

    @Test
    fun thePageStartsAtTheWaysToJoin() {
        assertEquals(JoinStep.Ways, joinPage().shown.step)
        // A Google or Apple account has chosen its way, so it starts at the questions.
        assertEquals(JoinStep.Form, joinPage(isFinishing = true).shown.step)
    }

    @Test
    fun goingBackToTheWaysForgetsWhatWasTyped() {
        val flow = flowWith()
        flow.fill()
        flow.backToWays()
        assertEquals(JoinStep.Ways, flow.shown.step)
        assertEquals(JoinForm(), flow.shown.form)
        assertTrue(auth.made.isEmpty())
    }

    @Test
    fun changingTheEmailKeepsOnlyTheAddress() {
        val flow = flowWith()
        flow.fill()
        flow.submit()
        flow.changeEmail()
        assertEquals(JoinStep.Form, flow.shown.step)
        assertEquals(JoinForm(email = "lia@example.com"), flow.shown.form)
    }

    @Test
    fun anEmptyFormNamesEveryProblemAtOnceAndSendsNothing() {
        val flow = flowWith()
        flow.submit()
        assertEquals(
            mapOf(
                JoinField.Email to JoinProblem.EmailInvalid,
                JoinField.Password to JoinProblem.PasswordTooShort,
                JoinField.Day to JoinProblem.BirthDateMissing,
            ),
            flow.shown.problems,
        )
        assertEquals(UsernameCheck.Answered(UsernameAnswer.TooShort), flow.shown.username)
        assertEquals(JoinField.Email, flow.shown.firstProblem)
        assertEquals(1, flow.shown.problemRound)
        assertTrue(auth.made.isEmpty() && database.names.isEmpty())
    }

    @Test
    fun aDateThatDoesNotExistIsRefused() {
        val flow = flowWith()
        flow.fill()
        flow.change(JoinField.Day, "31")
        flow.change(JoinField.Month, "2")
        flow.submit()
        assertEquals(mapOf(JoinField.Day to JoinProblem.BirthDateInvalid), flow.shown.problems)
        // Any of the three boxes can put it right, so the message goes with the first change.
        flow.change(JoinField.Month, "3")
        assertTrue(flow.shown.problems.isEmpty())
    }

    @Test
    fun someoneUnder13IsRefusedOnThePhoneAndNothingIsKeptOrSent() {
        val flow = flowWith()
        flow.fill(year = "2014")
        flow.submit()
        assertEquals(JoinStep.Under13, flow.shown.step)
        assertEquals(JoinForm(), flow.shown.form)
        assertTrue(auth.made.isEmpty())
    }

    @Test
    fun aCountrysOwnAgeIsNamed() {
        val strict = AgeRule("2", "AU", "", minimumAge = 13, parentalConsentBelow = 16, signupBlockedBelow = 16)
        val flow = flowWith(DataResult.Success(rules.copy(country = "AU", ageRule = strict)))
        flow.fill(year = "2012")
        flow.submit()
        assertEquals(JoinStep.UnderCountryAge(16), flow.shown.step)
        assertTrue(auth.made.isEmpty())
    }

    @Test
    fun whileJoiningIsForAdultsA17YearOldIsRefused() {
        val flow = flowWith(DataResult.Success(rules.copy(isAdultsOnly = true)))
        flow.fill(year = "2009")
        flow.submit()
        assertEquals(JoinStep.AdultsOnly, flow.shown.step)
    }

    @Test
    fun a14YearOldReadsThatAParentApprovesNext() {
        val flow = flowWith()
        flow.fill(year = "2012")
        assertEquals(16, flow.shown.parentAge)
        flow.change(JoinField.Year, "1997")
        assertNull(flow.shown.parentAge)
    }

    @Test
    fun aCountryWaitingForTheAgeCheckIsClosedBeforeAnythingIsTyped() {
        val waiting = rules.copy(country = "GB", needsAgeCheck = true)
        assertEquals(JoinStep.ClosedCountry("GB"), joinPage(DataResult.Success(waiting)).shown.step)
        val live = waiting.copy(isAgeCheckLive = true)
        assertEquals(JoinStep.Ways, joinPage(DataResult.Success(live)).shown.step)
    }

    @Test
    fun withoutTheRulesThePageSaysItCouldNotLoad() {
        val flow = flowWith(DataResult.Failure(DataProblem.Offline))
        assertEquals(ScreenState.Problem(DataProblem.Offline), flow.shown.rules)
        flow.fill()
        flow.submit()
        assertTrue(auth.made.isEmpty())
    }

    @Test
    fun theUsernameIsCheckedOnceTypingRests() = runBlocking {
        database.answers["check_handle"] = "\"taken\""
        val flow = flowWith()
        flow.change(JoinField.Username, "lia")
        flow.change(JoinField.Username, "lia.writes")
        assertEquals(UsernameCheck.Asking, flow.shown.username)
        val answered = withTimeout(5.seconds) { flow.state.first { it.username is UsernameCheck.Answered } }
        assertEquals(UsernameCheck.Answered(UsernameAnswer.Taken), answered.username)
        assertEquals(1, database.names.count { it == "check_handle" })
    }

    @Test
    fun aTakenUsernameStopsTheFormBeforeAnAccountIsMade() {
        database.answers["check_handle"] = "\"taken\""
        val flow = flowWith()
        flow.fill()
        flow.submit()
        assertEquals(JoinField.Username, flow.shown.firstProblem)
        assertEquals(1, flow.shown.problemRound)
        assertFalse("sign up" in auth.made)
    }

    @Test
    fun aUsernameThatCannotBeCheckedDoesNotStopJoining() {
        database.answers.remove("check_handle")
        val flow = flowWith()
        flow.fill()
        flow.submit()
        assertTrue("sign up" in auth.made)
    }

    @Test
    fun aThrowawayAddressIsSaidAtTheEmailField() {
        database.answers["email_domain_allowed"] = "false"
        val flow = flowWith()
        flow.fill()
        flow.submit()
        assertEquals(mapOf(JoinField.Email to JoinProblem.ThrowawayEmail), flow.shown.problems)
        assertEquals("lia.writes", flow.shown.form.username)
    }

    @Test
    fun theLinkCanBeSentAgainAfterAMinute() {
        val flow = flowWith()
        flow.fill()
        flow.submit()
        flow.resendLink()
        assertFalse("resend" in auth.made)
        now += 60.seconds
        flow.resendLink()
        assertTrue("resend" in auth.made)
        assertEquals(JoinMessage.SentAgain, flow.shown.message)
    }

    @Test
    fun aGoogleOrAppleAccountOwesOnlyAUsernameAndDate() {
        val flow = flowWith(isFinishing = true)
        flow.change(JoinField.Username, "lia.writes")
        flow.change(JoinField.Day, "16")
        flow.change(JoinField.Month, "8")
        flow.change(JoinField.Year, "1997")
        flow.submit()
        assertTrue(isFinished)
        assertTrue("finish_social_sign_up" in database.names)
    }

    @Test
    fun anUnfinishedAccountThatCannotJoinIsDropped() {
        val flow = flowWith(isFinishing = true)
        flow.fill(year = "2014")
        flow.submit()
        assertEquals(JoinStep.Under13, flow.shown.step)
        assertTrue("cancel_social_sign_up" in database.names)
        assertFalse(isFinished)
    }

    @Test
    fun cancelDropsTheUnfinishedAccountAndCloses() {
        val flow = flowWith(isFinishing = true)
        flow.cancel()
        assertTrue(isFinished)
        assertEquals("sign out", auth.made.last())
    }

    @Test
    fun aLoggedStateHoldsNothingTyped() {
        val flow = flowWith()
        flow.fill()
        assertFalse("lia" in flow.shown.toString() || "passphrase" in flow.shown.toString())
    }
}
