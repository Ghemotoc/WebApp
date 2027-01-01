/*
 * What Download data knows: the copies there are, and how making a new one goes (S1-E16-41; board J13).
 *
 * The work belongs to the page's view model, so it carries on while the phone turns and stops when
 * the member leaves the page.
 * Who calls it: DownloadDataScreen.
 * What it calls next: DataCopyRepository, and the maker it is given.
 */
package tech.ghemotoc.ui.settings

import kotlin.time.Clock
import kotlin.time.Instant
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataCopy
import tech.ghemotoc.data.DataCopyRepository
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.library.LibraryPageLoader

/** Where the newest copy has got to. */
sealed interface CopyStep {
    data object Resting : CopyStep

    data object Making : CopyStep

    /** The new copy is the first of the list. */
    data object Done : CopyStep

    /** @property isOpening true when a ready copy didn't open, false when none could be made. */
    data class Failed(val problem: DataProblem, val isOpening: Boolean) : CopyStep
}

/** The page's state and actions. */
class DataCopyModel(
    private val scope: CoroutineScope,
    signInState: Flow<SignInState>,
    private val copies: DataCopyRepository,
) {
    /** The finished copies, the newest first. One still being made has nothing to open. */
    val loader = LibraryPageLoader(scope, signInState) { copies.copies().map { all -> all.filter { it.isReady } } }

    private val currentStep = MutableStateFlow<CopyStep>(CopyStep.Resting)
    val step: StateFlow<CopyStep> = currentStep.asStateFlow()

    /** Makes a copy; a second press while one is being made does nothing. */
    fun ask(make: suspend () -> DataResult<Unit>) {
        if (currentStep.value == CopyStep.Making) return
        currentStep.value = CopyStep.Making
        scope.launch {
            when (val answer = make()) {
                is DataResult.Success -> {
                    loader.reloadAfterChange()
                    currentStep.value = CopyStep.Done
                }
                is DataResult.Failure -> currentStep.value = CopyStep.Failed(answer.problem, isOpening = false)
            }
        }
    }

    /** Asks for the address of a ready copy, which works for one minute, and hands it to [onAddress]. */
    fun open(copy: DataCopy, savedName: String, onAddress: (String) -> Unit) {
        scope.launch {
            when (val answer = copies.address(copy, savedName)) {
                is DataResult.Success -> onAddress(answer.value)
                is DataResult.Failure -> currentStep.value = CopyStep.Failed(answer.problem, isOpening = true)
            }
        }
    }
}

/** False once the seven days are over and the file is gone. */
fun DataCopy.isStillThere(now: Instant = Clock.System.now()): Boolean =
    expiresAt?.let(Instant::parseOrNull)?.let { it > now } ?: false
