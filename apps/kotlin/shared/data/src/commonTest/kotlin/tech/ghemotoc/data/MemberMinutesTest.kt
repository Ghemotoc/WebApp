/* Noting that a member used the app today (S1-E16-95). The clock is the test's own. */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.time.Duration
import kotlin.time.Duration.Companion.minutes
import kotlin.time.Duration.Companion.seconds
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.testTimeSource

@OptIn(ExperimentalCoroutinesApi::class)
class MemberMinutesTest {
    private val signIn = MutableStateFlow(SignInState.SignedIn)
    private val session = object : SessionRepository {
        override val signInState: Flow<SignInState> = signIn
        override suspend fun signOut(): DataResult<Unit> = DataResult.Success(Unit)
    }
    private val calls = FakeDatabaseCalls("""{"counted":true}""")
    private val home = ScreenInView(isReading = false)
    private val chapter = ScreenInView(isReading = true)

    private fun TestScope.minutes() = MemberMinutes(calls, session, testTimeSource, backgroundScope).apply { start() }

    private fun TestScope.wait(time: Duration) {
        advanceTimeBy(time)
        runCurrent()
    }

    @Test
    fun openingTheAppCountsAtOnceAndThenEachMinute() = runTest {
        val minutes = minutes()
        minutes.start()
        minutes.enter(home)
        runCurrent()
        assertEquals(listOf("note_active_minute"), calls.names)
        assertEquals("""{"is_reading":false}""", calls.sentArgs.single().toString())
        wait(1.minutes)
        assertEquals(2, calls.names.size)
    }

    @Test
    fun anotherScreenDoesNotStartTheMinuteAgain() = runTest {
        val minutes = minutes()
        minutes.enter(home)
        wait(40.seconds)
        minutes.leave(home)
        runCurrent()
        minutes.enter(chapter)
        wait(19.seconds)
        assertEquals(1, calls.names.size)
        wait(1.seconds)
        assertEquals("""{"is_reading":true}""", calls.sentArgs.last().toString())
        assertEquals(2, calls.names.size)
    }

    @Test
    fun aPhoneLeftOpenStopsCountingUntilATouch() = runTest {
        val minutes = minutes()
        minutes.enter(home)
        wait(30.minutes)
        assertEquals(3, calls.names.size)
        minutes.touched()
        wait(1.minutes)
        assertEquals(4, calls.names.size)
    }

    @Test
    fun nothingCountsInTheBackgroundAndComingBackCountsAtOnce() = runTest {
        val minutes = minutes()
        minutes.enter(home)
        runCurrent()
        minutes.leave(home)
        wait(10.minutes)
        assertEquals(1, calls.names.size)
        minutes.enter(home)
        runCurrent()
        assertEquals(2, calls.names.size)
    }

    @Test
    fun aVisitorSendsNothingAndTheNextMemberStartsAtOnce() = runTest {
        signIn.value = SignInState.SignedOut
        val minutes = minutes()
        minutes.enter(home)
        wait(5.minutes)
        assertEquals(0, calls.names.size)
        minutes.touched()
        signIn.value = SignInState.SignedIn
        runCurrent()
        assertEquals(1, calls.names.size)
        signIn.value = SignInState.SignedOut
        runCurrent()
        signIn.value = SignInState.SignedIn
        runCurrent()
        assertEquals(2, calls.names.size)
    }
}
