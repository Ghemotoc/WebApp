/*
 * Loads a page anyone may read, signed in or not (S1-E16-22). The Library's loader is for pages that
 * belong to a member.
 * Who calls it: the help pages and the legal pages.
 * What it calls next: the read it is given.
 */
package tech.ghemotoc.ui.pagetext

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.ScreenState

/** Keeps the page while the phone turns. @param read reads it; true asks for a fresh answer. */
class OpenPageModel<T>(private val read: suspend (isFresh: Boolean) -> DataResult<T>) : ViewModel() {
    private val current = MutableStateFlow<ScreenState<T>>(ScreenState.Loading)

    /** What the page draws. */
    val state: StateFlow<ScreenState<T>> = current.asStateFlow()

    init {
        load(isFresh = false)
    }

    /** Try again on Could not load. */
    fun tryAgain() {
        current.value = ScreenState.Loading
        load(isFresh = true)
    }

    private fun load(isFresh: Boolean) {
        viewModelScope.launch {
            current.value = when (val answer = read(isFresh)) {
                is DataResult.Failure -> ScreenState.Problem(answer.problem)
                is DataResult.Success -> ScreenState.Ready(answer.value)
            }
        }
    }
}
