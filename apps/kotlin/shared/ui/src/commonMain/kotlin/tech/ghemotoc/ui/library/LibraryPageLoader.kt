/*
 * When a Library page loads and what it keeps on screen meanwhile (APPS-LIB-1; the same rules as
 * Home's HomeLoader).
 * Who calls it: the Library's view models and models, each with its own way to read its page.
 * What it calls next: the read it was given.
 */
package tech.ghemotoc.ui.library

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState

/**
 * Loads one page and follows the sign-in state.
 *
 * @param scope runs the calls; cancelling it stops them.
 * @param signInState from SessionRepository.
 * @param whenSignedOut what the page shows with nobody signed in.
 * @param read reads the page for the signed-in member.
 */
class LibraryPageLoader<T>(
    private val scope: CoroutineScope,
    private val signInState: Flow<SignInState>,
    private val whenSignedOut: ScreenState<T> = ScreenState.Problem(DataProblem.SignedOut),
    private val read: suspend () -> DataResult<T>,
) {
    private val currentState = MutableStateFlow<ScreenState<T>>(ScreenState.Loading)
    private val currentlyRefreshing = MutableStateFlow(false)
    private var knownSignIn = SignInState.Checking
    private var running: Job? = null

    /** What the page draws. */
    val state: StateFlow<ScreenState<T>> = currentState.asStateFlow()

    /** True while the reader's own pull to refresh runs. */
    val isRefreshing: StateFlow<Boolean> = currentlyRefreshing.asStateFlow()

    /** The content on screen, or null while there is none. */
    val content: T? get() = (currentState.value as? ScreenState.Ready<T>)?.value

    init {
        scope.launch { signInState.distinctUntilChanged().collect { startFor(it) } }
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

    /** The page came back into view: newer content slides in; a problem leaves the page as it was. */
    fun refreshQuietly() {
        // A load already on its way brings the same answer.
        if (running?.isActive == true) return
        load(keepsPageOnProblem = true)
    }

    /** Something was just saved: reads the page again, in place of a load that began before it. */
    fun reloadAfterChange() = load(keepsPageOnProblem = true)

    /** Changes the content on screen, for an answer the page already knows (a removed story). */
    fun update(change: (T) -> T) {
        content?.let { currentState.value = ScreenState.Ready(change(it)) }
    }

    /** Someone signed in or out: the page before belongs to someone else, so it goes at once. */
    private fun startFor(signIn: SignInState) {
        knownSignIn = signIn
        tryAgain()
    }

    /** Reads the page for whoever is signed in; the newest load replaces one still running. */
    private fun load(keepsPageOnProblem: Boolean) {
        running?.cancel()
        if (knownSignIn != SignInState.SignedIn) {
            // While the saved session is still being read, nobody knows whose page to load.
            if (knownSignIn == SignInState.SignedOut) currentState.value = whenSignedOut
            currentlyRefreshing.value = false
            return
        }
        running = scope.launch {
            show(read(), keepsPageOnProblem)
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
