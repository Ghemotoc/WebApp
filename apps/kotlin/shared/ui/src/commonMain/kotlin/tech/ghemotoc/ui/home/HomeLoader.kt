/*
 * When Home loads and what it keeps on screen meanwhile (APPS-HUB-1).
 * Who calls it: HomeViewModel, with its own scope, so leaving the app's Home stops the calls.
 * What it calls next: HomeRepository.
 *
 * It isn't a ScreenStateLoader because Home comes back into view often: a quiet refresh keeps
 * the page as it was instead of flashing the skeleton each time.
 */
package tech.ghemotoc.ui.home

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState

/**
 * Loads Home and follows the sign-in state.
 *
 * @param scope runs the calls; cancelling it stops them.
 * @param signInState from SessionRepository.
 * @param repository reads the lists.
 * @param interfaceLanguage "ro" or "en".
 */
class HomeLoader(
    private val scope: CoroutineScope,
    private val signInState: Flow<SignInState>,
    private val repository: HomeRepository,
    private val interfaceLanguage: String,
) {
    private val currentState = MutableStateFlow<ScreenState<HomeContent>>(ScreenState.Loading)
    private val currentlyRefreshing = MutableStateFlow(false)
    private var knownSignIn = SignInState.Checking
    private var running: Job? = null

    /** What the screen draws. */
    val state: StateFlow<ScreenState<HomeContent>> = currentState.asStateFlow()

    /** True while the reader's own pull to refresh runs. */
    val isRefreshing: StateFlow<Boolean> = currentlyRefreshing.asStateFlow()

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

    /** Home came back into view: newer content slides in; a problem leaves the page as it was. */
    fun refreshQuietly() {
        // A load already on its way brings the same answer.
        if (running?.isActive == true) return
        load(keepsPageOnProblem = true)
    }

    /** Someone signed in or out: the page before belongs to someone else, so it goes at once. */
    private fun startFor(signIn: SignInState) {
        knownSignIn = signIn
        tryAgain()
    }

    /** Reads Home for whoever is signed in; the newest load replaces one still running. */
    private fun load(keepsPageOnProblem: Boolean) {
        running?.cancel()
        // While the saved session is still being read, nobody knows whose Home to load.
        if (knownSignIn == SignInState.Checking) {
            currentlyRefreshing.value = false
            return
        }
        running = scope.launch {
            val answer = if (knownSignIn == SignInState.SignedIn) {
                repository.memberHome(interfaceLanguage)
            } else {
                repository.visitorHome(interfaceLanguage)
            }
            show(answer, keepsPageOnProblem)
            currentlyRefreshing.value = false
        }
    }

    /** Puts [answer] on screen. */
    private fun show(answer: DataResult<HomeContent>, keepsPageOnProblem: Boolean) {
        when (answer) {
            is DataResult.Success -> currentState.value = ScreenState.Ready(answer.value)
            is DataResult.Failure -> {
                val hasPage = currentState.value is ScreenState.Ready
                if (!(keepsPageOnProblem && hasPage)) currentState.value = ScreenState.Problem(answer.problem)
            }
        }
    }
}
