/*
 * Knows, for the whole app, whether the signed-in account is closing (APPS-ME-2; the website's
 * AccountClosingGate and KeepByUsing).
 * Who calls it: AccountClosingGate around every screen, and Settings › Delete account, through
 * GhemotocBackend.accountDeletion.
 * What it calls next: AccountDeletionRepository.
 *
 * Two kinds of closing (Robert, 11 Nov 2026):
 *   - the member asked for it: every screen shows the closing page until they choose Keep the
 *     account, so a stray tap can't undo a deletion they asked for;
 *   - nobody used it for 5 years: opening the app is using it, so it is kept by itself.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.launch
import kotlin.time.Duration.Companion.minutes
import kotlin.time.Duration.Companion.seconds
import kotlin.time.Instant

/** The first wait before asking again when there was no answer, and the longest. */
private val firstWait = 10.seconds
private val longestWait = 5.minutes

/** Problems that may be gone a moment later; the others won't change by asking again. */
private val passingProblems = setOf(DataProblem.Offline, DataProblem.ServerError, DataProblem.Unknown)

/** What every screen has to know. */
sealed interface AccountClosing {
    /** Nothing to show: the account is open, unknown so far, or nobody is signed in. */
    data object No : AccountClosing

    /** The member closed the account; it is deleted for good on [deleteAfter]. */
    data class Requested(val deleteAfter: Instant) : AccountClosing

    /** The account closed because nobody used it, and is being opened again. */
    data class Reopening(val hasFailed: Boolean) : AccountClosing
}

/** Follows the account's state for as long as the app runs. */
class AccountDeletionKeeper internal constructor(
    private val repository: AccountDeletionRepository,
    session: SessionRepository,
    // One scope for the app's life: the state must not depend on which screen is open.
    private val scope: CoroutineScope = CoroutineScope(SupervisorJob() + Dispatchers.Default),
) {
    private val current = MutableStateFlow<AccountClosing>(AccountClosing.No)

    /** What the gate draws. */
    val closing: StateFlow<AccountClosing> = current.asStateFlow()

    init {
        scope.launch {
            // Signing in or out stops the question about the account before.
            session.signInState.distinctUntilChanged().collectLatest { signIn ->
                if (signIn != SignInState.Checking) current.value = AccountClosing.No
                if (signIn == SignInState.SignedIn) readUntilAnswered()
            }
        }
    }

    /** Reads the state again, for the page that closes the account. */
    suspend fun read(): DataResult<AccountDeletion> {
        val answer = repository.state()
        val account = (answer as? DataResult.Success)?.value ?: return answer
        when {
            account !is AccountDeletion.Closing -> current.value = AccountClosing.No
            account.isUnused -> reopen()
            else -> current.value = AccountClosing.Requested(account.deleteAfter)
        }
        return answer
    }

    /** Closes the account; the closing page then takes every screen's place. */
    suspend fun request(): DataResult<Unit> =
        repository.request().map { current.value = AccountClosing.Requested(it) }

    /** Keep the account. On a failure the closing page stays. */
    suspend fun keep(): DataResult<Unit> = repository.cancel().map { current.value = AccountClosing.No }

    /** Try again after an unused account couldn't be opened. */
    fun tryReopening() {
        scope.launch { reopen() }
    }

    /** Opens an unused account again: opening the app is using it. */
    private suspend fun reopen() {
        current.value = AccountClosing.Reopening(hasFailed = false)
        if (keep() is DataResult.Failure) current.value = AccountClosing.Reopening(hasFailed = true)
    }

    /** Asks until there is an answer, waiting longer each time: a phone often starts offline. */
    private suspend fun readUntilAnswered() {
        var wait = firstWait
        while ((read() as? DataResult.Failure)?.problem in passingProblems) {
            delay(wait)
            wait = minOf(wait * 2, longestWait)
        }
    }
}
