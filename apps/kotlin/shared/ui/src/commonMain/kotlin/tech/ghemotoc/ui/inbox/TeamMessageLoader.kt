/*
 * A message from the team: loading it and deleting it (S1-E16-69; the website's
 * src/features/team-messages/, story S1-E10-41).
 * Who calls it: TeamMessageViewModel, one per page, so leaving the page stops the loading.
 * What it calls next: PageLoader and InboxRepository.
 *
 * The words can be about somebody's safety. They are only ever in this page: nothing here keeps
 * them on the phone, logs them or puts them in an error (CLAUDE.md rule 12).
 */
package tech.ghemotoc.ui.inbox

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.state.PageLoader

/** What my_team_message() answers. @property words the message as the team wrote it. */
@Serializable
data class TeamMessageAnswer(val words: String, @SerialName("sent_at") val sentAt: String)

/**
 * What became of "Delete message".
 *
 * @property hasLeft the message is gone, so its page closes.
 */
data class TeamMessageDeleting(val isSaving: Boolean = false, val hasFailed: Boolean = false, val hasLeft: Boolean = false)

/** One message. @param noteId the notification it came with. */
class TeamMessageLoader(
    private val scope: CoroutineScope,
    signInState: Flow<SignInState>,
    private val repository: InboxRepository,
    private val noteId: String,
) {
    /** The message's loading rules and state; NotFound once it was deleted. */
    val loader = PageLoader(scope, signInState) { isMember -> forMember(isMember) { readMessage() } }

    private var isMarkedRead = false
    private val currentDeleting = MutableStateFlow(TeamMessageDeleting())

    /** How the deleting stands. */
    val deleting: StateFlow<TeamMessageDeleting> = currentDeleting.asStateFlow()

    /** Reads the message and, once it is in view, marks its note read: an email can open this page too. */
    private suspend fun readMessage(): DataResult<TeamMessageAnswer> {
        val answer = repository.teamMessage(noteId)
        if (answer is DataResult.Success && !isMarkedRead) {
            isMarkedRead = true
            scope.launch { repository.markNotesRead(listOf(noteId)) }
        }
        return answer
    }

    /** Deletes the message for good. One press counts once. */
    fun delete() {
        if (currentDeleting.value.isSaving) return
        currentDeleting.value = TeamMessageDeleting(isSaving = true)
        scope.launch {
            // A page that closes meanwhile doesn't stop it: the person asked for it to be gone.
            val isGone = withContext(NonCancellable) { repository.deleteTeamMessage(noteId) is DataResult.Success }
            currentDeleting.value = TeamMessageDeleting(hasLeft = isGone, hasFailed = !isGone)
        }
    }

    /** The question that didn't go through was closed. */
    fun forgetFailure() {
        currentDeleting.value = currentDeleting.value.copy(hasFailed = false)
    }
}

/** Keeps the message while the phone turns. */
class TeamMessageViewModel(backend: GhemotocBackend, noteId: String) : ViewModel() {
    /** The message. */
    val message = TeamMessageLoader(viewModelScope, backend.session.signInState, InboxRepository(backend.calls), noteId)
}
