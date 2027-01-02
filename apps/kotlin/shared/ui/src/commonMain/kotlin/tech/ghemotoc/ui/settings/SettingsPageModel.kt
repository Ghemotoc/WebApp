/*
 * A settings page whose choices save at once (APPS-ME-1).
 * Who calls it: the Privacy, Messages, Notifications and Blocked accounts pages.
 * What it calls next: MemberSettingsRepository, through the functions it is given.
 */
package tech.ghemotoc.ui.settings

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.library.LibraryPageLoader

/** A change on its way to the database; a class of its own, so two equal changes stay two. */
private class WaitingChange<T>(val apply: (T) -> T)

/**
 * Keeps what the database holds and lays the changes still on their way over it. A change shows
 * the moment it is picked; when it doesn't save, only that change goes back, and [hasFailed] says so.
 *
 * @param read reads the page's settings.
 */
class SettingsPageModel<T>(
    private val scope: CoroutineScope,
    signInState: Flow<SignInState>,
    read: suspend () -> DataResult<T>,
) {
    private val loader = LibraryPageLoader(scope, signInState, read = read)
    private val waiting = MutableStateFlow<List<WaitingChange<T>>>(emptyList())
    private val lastFailed = MutableStateFlow(false)
    private val oneAtATime = Mutex()

    /** What the page draws. */
    val state: StateFlow<ScreenState<T>> = combine(loader.state, waiting) { saved, changes ->
        if (saved is ScreenState.Ready) {
            ScreenState.Ready(changes.fold(saved.value) { value, change -> change.apply(value) })
        } else {
            saved
        }
    }.stateIn(scope, SharingStarted.Eagerly, ScreenState.Loading)

    /** True after a change that didn't save, until the next one is made. */
    val hasFailed: StateFlow<Boolean> = lastFailed.asStateFlow()

    /** Try again on Could not load. */
    fun tryAgain() = loader.tryAgain()

    /**
     * Shows a change and saves it. Changes are sent in the order they were made, so the last one
     * picked is the one the database keeps.
     *
     * @param apply the settings with the change made.
     * @param save sends it.
     */
    fun change(apply: (T) -> T, save: suspend () -> DataResult<Unit>) {
        if (loader.content == null) return
        val change = WaitingChange(apply)
        lastFailed.value = false
        waiting.update { it + change }
        scope.launch {
            val answer = oneAtATime.withLock { save() }
            if (answer is DataResult.Success) loader.update(apply) else lastFailed.value = true
            waiting.update { it - change }
        }
    }

    /**
     * The same as [change], for a page where the database works something out from the choice, such
     * as a streak: once it is saved, the page is read again.
     */
    fun changeAndReadAgain(apply: (T) -> T, save: suspend () -> DataResult<Unit>) =
        change(apply) { save().also { if (it is DataResult.Success) loader.reloadAfterChange() } }
}
