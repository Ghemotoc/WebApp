/*
 * Loads a writer's page and does what the reader asks on it (APPS-HUB-6).
 * Who calls it: WriterViewModel, one per screen, so leaving the screen stops the calls.
 * What it calls next: PageLoader for loading, WriterRepository for the calls.
 */
package tech.ghemotoc.ui.writer

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.state.PageLoader

/** Something that didn't work, said in one line at the foot of the page. */
enum class WriterNotice { FollowNotSaved, FollowNotAllowed, NotUnblocked }

/**
 * One writer's page.
 *
 * @param handle the writer's username.
 * @param isOnline asks the database whether that writer shows as online to the reader.
 * @param onFollowed the reader now follows them.
 */
class WriterLoader(
    private val scope: CoroutineScope,
    signInState: Flow<SignInState>,
    private val repository: WriterRepository,
    private val handle: String,
    private val isOnline: suspend (handle: String) -> Boolean,
    private val onFollowed: () -> Unit = {},
) {
    /** The page's loading rules and state. */
    val loader = PageLoader(scope, signInState) { isMember -> repository.page(handle, isMember) }

    private val currentNotice = MutableStateFlow<WriterNotice?>(null)
    private val online = MutableStateFlow(false)
    private var isSaving = false

    /** The line to show, or null. */
    val notice: StateFlow<WriterNotice?> = currentNotice.asStateFlow()

    /** True while the writer shows as online to the reader (S1-E16-98). */
    val isWriterOnline: StateFlow<Boolean> = online.asStateFlow()

    /** Asks again whether the writer is online; only for a page whose [WriterContent.canBeOnline] is true. */
    fun askOnline() {
        scope.launch { online.value = isOnline(handle) }
    }

    /** The line was shown. */
    fun noticeShown() {
        currentNotice.value = null
    }

    /** Follows the writer, or stops following them. */
    fun follow(shouldFollow: Boolean) = save {
        when (val answer = repository.setFollow(handle, shouldFollow)) {
            is DataResult.Success -> {
                loader.change { it.copy(follow = answer.value) }
                if (shouldFollow) onFollowed()
            }
            is DataResult.Failure -> {
                val isRefused = answer.problem == DataProblem.NotAllowed
                currentNotice.value = if (isRefused) WriterNotice.FollowNotAllowed else WriterNotice.FollowNotSaved
            }
        }
    }

    /** Ends the block; the page then loads again, now with the writer's stories. */
    fun unblock() = save {
        when (repository.unblock(handle)) {
            is DataResult.Success -> loader.tryAgain()
            is DataResult.Failure -> currentNotice.value = WriterNotice.NotUnblocked
        }
    }

    /** Runs one change at a time, so a double tap saves once. */
    private fun save(change: suspend () -> Unit) {
        if (isSaving) return
        isSaving = true
        scope.launch {
            change()
            isSaving = false
        }
    }
}

/** Keeps a writer's page while the phone turns. */
class WriterViewModel(backend: GhemotocBackend, language: String, handle: String) : ViewModel() {
    /** The page. */
    val writer = WriterLoader(
        viewModelScope,
        backend.session.signInState,
        WriterRepository(backend.calls, language),
        handle,
        backend.onlineStatus::isOnline,
        backend.phoneNotifications::followed,
    )
}
