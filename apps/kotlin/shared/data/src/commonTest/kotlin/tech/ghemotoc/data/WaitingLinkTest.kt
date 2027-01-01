/*
 * The address that waits for its confirmation (S1-E16-66): what the phone keeps, what it shows and
 * when it forgets, by PRIVACY's rules of 1 Jan 2027.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.UnconfinedTestDispatcher
import kotlinx.coroutines.test.runTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.time.Duration.Companion.days
import kotlin.time.Duration.Companion.minutes
import kotlin.time.Instant

private const val STORED = "waiting-link"

@OptIn(ExperimentalCoroutinesApi::class)
class WaitingLinkTest {
    private val store = MemoryDeviceStore()
    private val account = MutableStateFlow(SignInState.SignedOut)
    private var now = Instant.parse("2027-01-01T10:00:00Z")
    private var answer: AuthAnswer = AuthAnswer.Done
    private val sentTo = mutableListOf<String>()

    private val session = object : SessionRepository {
        override val signInState = account
        override suspend fun signOut() = DataResult.Success(Unit)
    }

    private val auth = object : AuthCalls by UnavailableAuthCalls {
        override suspend fun resendConfirmation(email: String): AuthAnswer {
            sentTo += email
            return answer
        }
    }

    /** The app as it opens: a new keeper over what the phone kept. */
    private fun TestScope.openedApp() = WaitingLinkKeeper(
        store,
        session,
        SignUpRepository(auth, UnavailableDatabaseCalls, { SignUpConnection() }, { null }),
        now = { now },
        scope = TestScope(UnconfinedTestDispatcher(testScheduler)),
    ).also { it.start() }

    @Test
    fun thePhoneKeepsOnlyTheAddressAndTheFirstDay() = runTest {
        openedApp().linkSent(" lia.writes@example.com ")
        assertEquals("20819 lia.writes@example.com", store.read(STORED))
    }

    @Test
    fun theAddressShowsPartlyHiddenAfterTheAppWasClosed() = runTest {
        openedApp().linkSent("lia.writes@example.com")
        assertEquals("l•••@example.com", openedApp().link.value?.hiddenAddress)
    }

    @Test
    fun thirtyDaysAfterTheFirstLinkTheAddressIsGone() = runTest {
        val app = openedApp()
        app.linkSent("lia@example.com")
        now += 29.days
        // Sending and joining again with the same address don't start the 30 days again.
        app.sendAgain()
        app.linkSent("Lia@example.com")
        assertNotNull(openedApp().link.value)
        now += 1.days
        assertNull(openedApp().link.value)
        assertNull(store.read(STORED))
    }

    @Test
    fun anAppThatStaysOpenForgetsItWhenWriteOpens() = runTest {
        val app = openedApp()
        app.linkSent("lia@example.com")
        now += 30.days
        app.refresh()
        assertNull(app.link.value)
        assertNull(store.read(STORED))
    }

    @Test
    fun aFirstDayInTheFutureIsForgotten() = runTest {
        openedApp().linkSent("lia@example.com")
        now -= 2.days
        assertNull(openedApp().link.value)
        assertNull(store.read(STORED))
    }

    @Test
    fun loggingInWithAnyAccountForgetsIt() = runTest {
        val app = openedApp()
        app.linkSent("lia@example.com")
        account.value = SignInState.SignedIn
        assertNull(app.link.value)
        assertNull(store.read(STORED))
    }

    @Test
    fun anotherEmailForgetsIt() = runTest {
        val app = openedApp()
        app.linkSent("lia@example.com")
        app.forget()
        assertNull(app.link.value)
        assertNull(store.read(STORED))
    }

    @Test
    fun sendingAgainGivesTheSameAnswerWhateverTheServiceSays() = runTest {
        val app = openedApp()
        app.linkSent("lia@example.com")
        val answers = listOf(
            AuthAnswer.Done,
            AuthAnswer.Refused("over_email_send_rate_limit", DataProblem.TooMany),
            AuthAnswer.Refused("email_exists", DataProblem.Refused),
            AuthAnswer.Failed(DataProblem.ServerError),
        )
        answers.forEach {
            answer = it
            assertEquals(LinkAgainResult.Answered, app.sendAgain(), "$it")
            assertEquals(now + 1.minutes, app.link.value?.canSendAgainAt)
        }
        assertEquals(List(answers.size) { "lia@example.com" }, sentTo)
    }

    @Test
    fun withoutAConnectionThePersonCanTryAgainAtOnce() = runTest {
        openedApp().linkSent("lia@example.com")
        val app = openedApp()
        answer = AuthAnswer.Failed(DataProblem.Offline)
        assertEquals(LinkAgainResult.Offline, app.sendAgain())
        assertNull(app.link.value?.canSendAgainAt)
    }
}
