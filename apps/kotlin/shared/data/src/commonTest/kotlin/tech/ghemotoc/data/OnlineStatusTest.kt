/*
 * Tests "Show when I'm online" (S1-E16-98; story S1-E13-01 on the website).
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlin.time.Duration.Companion.minutes
import kotlin.time.Duration.Companion.seconds
import kotlin.time.TestTimeSource

private const val READ = "my_privacy_settings"
private const val SAY = "note_i_am_online"

@OptIn(ExperimentalCoroutinesApi::class)
class OnlineStatusTest {
    private val signIn = MutableStateFlow(SignInState.SignedIn)
    private val session = object : SessionRepository {
        override val signInState: Flow<SignInState> = signIn
        override suspend fun signOut(): DataResult<Unit> = DataResult.Success(Unit)
    }
    private val clock = TestTimeSource()

    private fun database(isChosen: Boolean) = DatabaseByName(
        mapOf(READ to """{"shows_online_status":$isChosen}""", SAY to "{}", "who_is_online" to """["Ink_Wolf"]"""),
    )

    private fun TestScope.keeper(calls: DatabaseByName) =
        OnlineStatusKeeper(calls, MemberSettingsRepository(calls, UnavailableTableReads), session, clock, backgroundScope)

    /** The app is in front for the first time, or once more after [minutes]. */
    private fun TestScope.open(keeper: OnlineStatusKeeper, minutes: Int = 0) {
        clock += minutes.minutes
        keeper.appIsOpen()
        runCurrent()
    }

    @Test
    fun aMemberWhoChoseItIsShownOnceAMinute() = runTest {
        val calls = database(isChosen = true)
        val keeper = keeper(calls)
        open(keeper)
        open(keeper, minutes = 1)
        assertEquals(listOf(READ, SAY, SAY), calls.names, "the choice is read once")
    }

    @Test
    fun openingManyPagesSaysItOnlyOnce() = runTest {
        val calls = database(isChosen = true)
        val keeper = keeper(calls)
        repeat(5) {
            open(keeper)
            clock += 5.seconds
        }
        assertEquals(1, calls.names.count { it == SAY })
    }

    @Test
    fun nothingIsSentWithTheChoiceOff() = runTest {
        val calls = database(isChosen = false)
        val keeper = keeper(calls)
        repeat(3) { open(keeper, minutes = 1) }
        assertEquals(listOf(READ), calls.names)
    }

    @Test
    fun nothingIsSentForAVisitor() = runTest {
        signIn.value = SignInState.SignedOut
        val calls = database(isChosen = true)
        open(keeper(calls))
        assertTrue(calls.names.isEmpty())
    }

    @Test
    fun aChoiceThatCannotBeReadCountsAsNoAndIsAskedAgain() = runTest {
        val calls = DatabaseByName(emptyMap())
        val keeper = keeper(calls)
        open(keeper)
        open(keeper, minutes = 1)
        assertEquals(listOf(READ, READ), calls.names)
    }

    @Test
    fun theSwitchWorksAtOnce() = runTest {
        val calls = database(isChosen = false)
        val keeper = keeper(calls)
        open(keeper)
        keeper.choiceSaved(true)
        runCurrent()
        assertEquals(listOf(READ, SAY), calls.names)
        keeper.choiceSaved(false)
        open(keeper, minutes = 1)
        assertEquals(listOf(READ, SAY), calls.names, "off stops it")
    }

    @Test
    fun theChoiceIsReadAgainAfterTheAppWasAway() = runTest {
        val calls = database(isChosen = false)
        val keeper = keeper(calls)
        open(keeper)
        open(keeper, minutes = 6)
        assertEquals(listOf(READ, READ), calls.names)
    }

    @Test
    fun theNextAccountHasItsOwnChoice() = runTest {
        val calls = database(isChosen = true)
        val keeper = keeper(calls)
        open(keeper)
        signIn.value = SignInState.SignedOut
        runCurrent()
        signIn.value = SignInState.SignedIn
        open(keeper)
        assertEquals(listOf(READ, SAY, READ, SAY), calls.names)
    }

    @Test
    fun aWriterIsOnlineWhenTheDatabaseNamesThem() = runTest {
        val calls = database(isChosen = false)
        val keeper = keeper(calls)
        assertTrue(keeper.isOnline("ink_wolf"))
        assertEquals("""{"wanted_handles":["ink_wolf"]}""", calls.sentArgs["who_is_online"].toString())
        assertFalse(keeper.isOnline("somebody_else"))
        assertFalse(keeper(DatabaseByName(emptyMap())).isOnline("ink_wolf"), "offline says nothing about them")
    }
}
