/*
 * Tests closing an account, keeping it, and what every screen learns about it (APPS-ME-2).
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import kotlinx.datetime.TimeZone
import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonObject
import tech.ghemotoc.core.rules.CalendarDay
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.time.Instant

private const val OPEN = """{"state":"open","signed_in_recently":true,"deletion_days":14}"""
private const val LAST_DAY = "2027-01-06T01:57:00.5+00:00"
private const val ASKED_FOR = """{"state":"closing","delete_after":"$LAST_DAY","reason":"requested"}"""
private const val UNUSED = """{"state":"closing","delete_after":"$LAST_DAY","reason":"unused"}"""

@OptIn(ExperimentalCoroutinesApi::class)
class AccountDeletionTest {
    private val lastDay = Instant.parse(LAST_DAY)
    private val signIn = MutableStateFlow(SignInState.SignedIn)
    private val session = object : SessionRepository {
        override val signInState: Flow<SignInState> = signIn
        override suspend fun signOut(): DataResult<Unit> = DataResult.Success(Unit)
    }

    /** The three functions; [problems] makes one of them fail. */
    private class Account(var state: String) : DatabaseCalls {
        val problems = mutableMapOf<String, DataResult.Failure>()
        val asked = mutableListOf<String>()

        override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
            asked.add(name)
            problems[name]?.let { return it }
            val text = when (name) {
                "my_account_deletion" -> state
                "request_account_deletion" -> """{"delete_after":"$LAST_DAY"}"""
                else -> "{}"
            }
            return DataResult.Success(DataJson.decodeFromString(result, text))
        }
    }

    private fun TestScope.keeper(account: Account): AccountDeletionKeeper {
        val keeper = AccountDeletionKeeper(AccountDeletionRepository(account), session, backgroundScope)
        runCurrent()
        return keeper
    }

    @Test
    fun anOpenAccountSaysWhetherItsLogInIsFresh() = runTest {
        val state = AccountDeletionRepository(Account(OPEN)).state()
        assertEquals(DataResult.Success(AccountDeletion.Open(signedInRecently = true, deletionDays = 14)), state)
    }

    @Test
    fun anAccountTheMemberClosedStaysClosedUntilTheyKeepIt() = runTest {
        val account = Account(ASKED_FOR)
        val keeper = keeper(account)
        assertEquals(AccountClosing.Requested(lastDay), keeper.closing.value)
        assertEquals(listOf("my_account_deletion"), account.asked)
        keeper.keep()
        assertEquals(AccountClosing.No, keeper.closing.value)
    }

    @Test
    fun keepingThatFailsLeavesTheAccountClosing() = runTest {
        val account = Account(ASKED_FOR)
        account.problems["cancel_account_deletion"] = DataResult.Failure(DataProblem.Offline)
        val keeper = keeper(account)
        keeper.keep()
        assertEquals(AccountClosing.Requested(lastDay), keeper.closing.value)
    }

    @Test
    fun openingTheAppKeepsAnAccountNobodyUsed() = runTest {
        val account = Account(UNUSED)
        val keeper = keeper(account)
        assertEquals(listOf("my_account_deletion", "cancel_account_deletion"), account.asked)
        assertEquals(AccountClosing.No, keeper.closing.value)
    }

    @Test
    fun anUnusedAccountThatCouldNotOpenCanBeTriedAgain() = runTest {
        val account = Account(UNUSED)
        account.problems["cancel_account_deletion"] = DataResult.Failure(DataProblem.Offline)
        val keeper = keeper(account)
        assertEquals(AccountClosing.Reopening(hasFailed = true), keeper.closing.value)
        account.problems.clear()
        keeper.tryReopening()
        runCurrent()
        assertEquals(AccountClosing.No, keeper.closing.value)
    }

    @Test
    fun closingTheAccountShowsOnEveryScreenAtOnce() = runTest {
        val keeper = keeper(Account(OPEN))
        assertEquals(DataResult.Success(Unit), keeper.request())
        assertEquals(AccountClosing.Requested(lastDay), keeper.closing.value)
    }

    @Test
    fun aRefusedClosingKeepsItsHintAndTheAccount() = runTest {
        val account = Account(OPEN)
        val refusal = DataResult.Failure(DataProblem.Refused, SIGN_IN_AGAIN_HINT)
        account.problems["request_account_deletion"] = refusal
        val keeper = keeper(account)
        assertEquals(refusal, keeper.request())
        assertEquals(AccountClosing.No, keeper.closing.value)
    }

    @Test
    fun aPhoneThatStartsOfflineAsksAgain() = runTest {
        val account = Account(ASKED_FOR)
        account.problems["my_account_deletion"] = DataResult.Failure(DataProblem.Offline)
        val keeper = keeper(account)
        assertEquals(AccountClosing.No, keeper.closing.value)
        account.problems.clear()
        advanceTimeBy(11_000)
        assertEquals(AccountClosing.Requested(lastDay), keeper.closing.value)
    }

    @Test
    fun loggingOutTakesTheClosingPageAway() = runTest {
        val keeper = keeper(Account(ASKED_FOR))
        signIn.value = SignInState.SignedOut
        runCurrent()
        assertEquals(AccountClosing.No, keeper.closing.value)
    }

    @Test
    fun aDayFollowsTheDevicesClock() {
        val lateEvening = Instant.parse("2026-12-31T23:30:00Z")
        assertEquals(CalendarDay(2026, 12, 31), dayOf(lateEvening, TimeZone.UTC))
        assertEquals(CalendarDay(2027, 1, 1), dayOf(lateEvening, TimeZone.of("UTC+2")))
    }
}
