/*
 * When a page loads and what it keeps on screen meanwhile (APPS-HUB-1; shared since APPS-HUB-2).
 * Who calls it: a screen's view model, with its own scope, so leaving the screen stops the calls.
 * What it calls next: the screen's repository, through [fetch].
 *
 * It isn't a ScreenStateLoader because these pages come back into view often and depend on who is
 * signed in: a quiet refresh keeps the page as it was instead of flashing the skeleton.
 * After a block or an unblock every open page reads itself again (S1-E16-92).
 */
package tech.ghemotoc.ui.state

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.launch
import tech.ghemotoc.data.BlockRepository
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState

/**
 * Loads one page and follows the sign-in state.
 *
 * @param scope runs the calls; cancelling it stops them.
 * @param signInState from SessionRepository.
 * @param fetch reads the page for a member (true) or a visitor (false).
 */
open class PageLoader<T>(
    private val scope: CoroutineScope,
    signInState: Flow<SignInState>,
    private val fetch: suspend (isMember: Boolean) -> DataResult<T>,
) {
    private val currentState = MutableStateFlow<ScreenState<T>>(ScreenState.Loading)
    private val currentlyRefreshing = MutableStateFlow(false)
    private var knownSignIn = SignInState.Checking
    private var running: Job? = null

    /** What the screen draws. */
    val state: StateFlow<ScreenState<T>> = currentState.asStateFlow()

    /** True while the reader's own pull to refresh runs. */
    val isRefreshing: StateFlow<Boolean> = currentlyRefreshing.asStateFlow()

    /** The page on screen, or null while there is none. */
    val page: T? get() = (currentState.value as? ScreenState.Ready)?.value

    init {
        scope.launch { signInState.distinctUntilChanged().collect { startFor(it) } }
        // The page may show words of the person who was just blocked. What is no longer there has to go, so
        // a problem is shown instead of the old page.
        scope.launch { BlockRepository.changes.collect { load(keepsPageOnProblem = false) } }
    }

    /** Try again on Could not load: back to the skeleton, then the answer. */
    fun tryAgain() {
        currentState.value = ScreenState.Loading
        load(keepsPageOnProblem = false)
    }

    /** The reader pulled the page down: they asked, so a problem is shown. */
    fun refresh() {
        currentlyRefreshing.value = true
        load(keepsPageOnProblem = false)
    }

    /** The page came back into view: newer content slides in; a problem leaves it as it was. */
    fun refreshQuietly() {
        // A load already on its way brings the same answer.
        if (running?.isActive == true) return
        load(keepsPageOnProblem = true)
    }

    /**
     * Changes the page on screen after the reader did something, without asking for all of it.
     * A load on its way is dropped: it may have read the database before the change.
     */
    fun change(edit: (T) -> T) {
        val shown = page ?: return
        running?.cancel()
        currentlyRefreshing.value = false
        currentState.value = ScreenState.Ready(edit(shown))
    }

    /** Someone signed in or out: the page before belongs to someone else, so it goes at once. */
    private fun startFor(signIn: SignInState) {
        knownSignIn = signIn
        tryAgain()
    }

    /** Reads the page for whoever is signed in; the newest load replaces one still running. */
    private fun load(keepsPageOnProblem: Boolean) {
        running?.cancel()
        // While the saved session is still being read, nobody knows whose page to load.
        if (knownSignIn == SignInState.Checking) {
            currentlyRefreshing.value = false
            return
        }
        running = scope.launch {
            show(fetch(knownSignIn == SignInState.SignedIn), keepsPageOnProblem)
            currentlyRefreshing.value = false
        }
    }

    /** Puts [answer] on screen. */
    private fun show(answer: DataResult<T>, keepsPageOnProblem: Boolean) {
        when (answer) {
            is DataResult.Success -> currentState.value = ScreenState.Ready(answer.value)
            is DataResult.Failure -> {
                val hasPage = currentState.value is ScreenState.Ready
                if (!(keepsPageOnProblem && hasPage)) currentState.value = ScreenState.Problem(answer.problem)
            }
        }
    }
}
