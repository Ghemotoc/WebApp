/*
 * What a screen shows while it loads, when it has content, when there is none, and when a
 * call failed (APPS-3).
 * Who calls it: view models in :shared:ui, through ScreenStateLoader.
 * What it calls next: nothing; the screens draw one view per state.
 *
 * Every screen designs these four states (Catalan, 2026; Morgan, 2025): an empty Library and a
 * lost connection are screens too, never a blank page or a spinner that never ends.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

/** One screen's state. */
sealed interface ScreenState<out T> {
    /** Waiting for the first answer: show the skeleton blocks. */
    data object Loading : ScreenState<Nothing>

    /** The content to show. */
    data class Ready<out T>(val value: T) : ScreenState<T>

    /** The call worked but there is nothing to show: show the empty state with its next step. */
    data object Empty : ScreenState<Nothing>

    /** The call failed: show the message for [problem] and, where it helps, Try again. */
    data class Problem(val problem: DataProblem) : ScreenState<Nothing>
}

/** The screen state for a repository's answer; [isEmpty] says when a value has nothing to show. */
fun <T> DataResult<T>.toScreenState(isEmpty: (T) -> Boolean = { false }): ScreenState<T> =
    when (this) {
        is DataResult.Failure -> ScreenState.Problem(problem)
        is DataResult.Success -> if (isEmpty(value)) ScreenState.Empty else ScreenState.Ready(value)
    }

/**
 * Loads one screen's content into a [StateFlow] the screen collects.
 * A view model makes one with its viewModelScope, so leaving the screen cancels the call.
 * A new [load] cancels the one still running: a double tap or a fast Try again loads once.
 */
class ScreenStateLoader<T>(
    private val scope: CoroutineScope,
    private val isEmpty: (T) -> Boolean = { false },
) {
    private val current = MutableStateFlow<ScreenState<T>>(ScreenState.Loading)
    private var running: Job? = null

    /** The state the screen draws. */
    val state: StateFlow<ScreenState<T>> = current.asStateFlow()

    /** Shows Loading, runs [fetch] and shows its answer. */
    fun load(fetch: suspend () -> DataResult<T>) {
        running?.cancel()
        running = scope.launch {
            current.value = ScreenState.Loading
            current.value = fetch().toScreenState(isEmpty)
        }
    }
}
