/*
 * What happens on the age check, without any drawing (S1-E16-21; boards H09 and H10).
 * Who calls it: AgeCheckViewModel, and AgeCheckScreen through it.
 * What it calls next: AgeCheckRepository to start a check and to ask how it went.
 *
 * Nothing that Didit's page or the way back says is believed: each time the member is back, the
 * app asks the database (Quinn, 23 Dec 2026). A forged way back can only make the app ask once more.
 */
package tech.ghemotoc.ui.agecheck

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlin.time.Duration
import kotlin.time.Duration.Companion.seconds
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.core.api.AgeCheckFailure
import tech.ghemotoc.data.AgeCheck
import tech.ghemotoc.data.AgeCheckStart
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.ScreenState

/** How often to ask while a result is on its way, and when to stop asking (the website's one minute). */
class AgeCheckWaits(val between: Duration = 3.seconds, val longest: Duration = 60.seconds)

/**
 * Everything the screen shows.
 *
 * @property step the page, or loading, or the problem that stopped it.
 * @property pageToOpen Didit's page, until it is open.
 * @property refusal why a check couldn't start.
 */
data class AgeCheckState(
    val step: ScreenState<AgeCheckStep> = ScreenState.Loading,
    val pageToOpen: String? = null,
    val refusal: AgeCheckFailure.Error? = null,
    val isBusy: Boolean = false,
) {
    // Written by hand so a log can never hold the page's address (rule 12).
    override fun toString(): String = "AgeCheckState($step)"
}

/** Runs the check. @param scope runs the calls; cancelling it stops them. */
class AgeCheckFlow(
    private val scope: CoroutineScope,
    private val read: suspend () -> DataResult<AgeCheck>,
    private val startCheck: suspend () -> AgeCheckStart,
    private val waits: AgeCheckWaits = AgeCheckWaits(),
) {
    private val current = MutableStateFlow(AgeCheckState())
    private var hasStarted = false
    private var waiting: Job? = null

    /** What the screen draws. */
    val state: StateFlow<AgeCheckState> = current.asStateFlow()

    /** Asks how the check stands: when the screen opens, each time the member is back, and on "Check again". */
    fun look() {
        if (current.value.isBusy) return
        waiting?.cancel()
        waiting = scope.launch { askUntilThereIsAResult() }
    }

    /** Try again, after the page couldn't load. */
    fun tryAgain() {
        current.update { it.copy(step = ScreenState.Loading) }
        look()
    }

    /** "Continue with Didit". */
    fun start() {
        if (current.value.isBusy) return
        waiting?.cancel()
        current.update { it.copy(isBusy = true, refusal = null) }
        scope.launch {
            when (val started = startCheck()) {
                is AgeCheckStart.Opens -> {
                    hasStarted = true
                    current.update { it.copy(isBusy = false, pageToOpen = started.address) }
                }
                is AgeCheckStart.Refused -> refused(started.reason)
            }
        }
    }

    /** Didit's page is on screen. */
    fun pageOpened() = current.update { it.copy(pageToOpen = null) }

    /** The phone couldn't open it. */
    fun pageFailed() = current.update { it.copy(pageToOpen = null, refusal = AgeCheckFailure.Error.UNAVAILABLE) }

    /** Says why no check started; one that isn't needed has a page of its own. */
    private fun refused(reason: AgeCheckFailure.Error) = current.update {
        when (reason) {
            AgeCheckFailure.Error.NOT_NEEDED -> it.copy(isBusy = false, step = ScreenState.Ready(AgeCheckStep.NothingToDo))
            else -> it.copy(isBusy = false, refusal = reason)
        }
    }

    /** Asks now, and again while a result is on its way, for a minute at most. */
    private suspend fun askUntilThereIsAResult() {
        val rounds = (waits.longest / waits.between).toInt()
        repeat(rounds) {
            val isOnItsWay = ask(hasWaited = false)
            if (!isOnItsWay) return
            delay(waits.between)
        }
        ask(hasWaited = true)
    }

    /** Asks once and shows the answer. @return true while a result is on its way. */
    private suspend fun ask(hasWaited: Boolean): Boolean {
        val step = when (val answer = read()) {
            is DataResult.Success -> stepFor(answer.value, hasStarted, hasWaited)
            is DataResult.Failure -> return problem(answer.problem)
        }
        current.update { it.copy(step = ScreenState.Ready(step)) }
        return step == AgeCheckStep.Checking
    }

    /** A lost connection keeps what is on screen; only a page with nothing to show says so. */
    private fun problem(problem: DataProblem): Boolean {
        val shown = current.value.step
        if (shown is ScreenState.Ready) return shown.value == AgeCheckStep.Checking
        current.update { it.copy(step = ScreenState.Problem(problem)) }
        return false
    }
}

/** Keeps the check while the phone turns. */
class AgeCheckViewModel(backend: GhemotocBackend) : ViewModel() {
    /** The check. */
    val flow = AgeCheckFlow(viewModelScope, backend.ageCheck::read, backend.ageCheck::start)
}
