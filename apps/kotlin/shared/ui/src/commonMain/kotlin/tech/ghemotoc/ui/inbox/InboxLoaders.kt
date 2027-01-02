/*
 * When the Inbox's lists load and what the member does on them (S1-E16-23).
 * Who calls it: InboxViewModel and RequestsViewModel, one per screen, so leaving stops the calls.
 * What it calls next: PageLoader for loading, InboxRepository for the calls.
 */
package tech.ghemotoc.ui.inbox

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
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

/** The notes on screen. @property hasOlderFailed the next page didn't come; the member can ask again. */
data class NotesPage(val notes: List<NoteAnswer>, val hasOlder: Boolean, val hasOlderFailed: Boolean = false)

/** Something in the Inbox that didn't work or was done, said in one line at the foot of the page. */
enum class InboxNotice { NotMarked, RequestAccepted, RequestDeleted, SaidNoThanks, NotSaved }

/** A page only a member has: a visitor gets the ways in. */
internal suspend fun <T> forMember(isMember: Boolean, read: suspend () -> DataResult<T>): DataResult<T> =
    if (isMember) read() else DataResult.Failure(DataProblem.SignedOut)

/** The notifications. */
class NotesLoader(private val scope: CoroutineScope, signInState: Flow<SignInState>, private val repository: InboxRepository) {
    /** The page's loading rules and state. */
    val loader = PageLoader(scope, signInState) { isMember -> forMember(isMember) { firstPage() } }

    private val currentNotice = MutableStateFlow<InboxNotice?>(null)
    private var older: Job? = null

    /** The line to show, or null. */
    val notice: StateFlow<InboxNotice?> = currentNotice.asStateFlow()

    /** The line was shown. */
    fun noticeShown() {
        currentNotice.value = null
    }

    private suspend fun firstPage(): DataResult<NotesPage> = when (val answer = repository.notes()) {
        is DataResult.Failure -> answer
        is DataResult.Success -> DataResult.Success(NotesPage(answer.value.notifications, answer.value.hasMore))
    }

    /** The page came back into view. Someone further down the list keeps the older notes on screen. */
    fun refreshQuietly() {
        val shown = loader.page
        if (shown == null || shown.notes.size <= NOTES_IN_A_PAGE) loader.refreshQuietly()
    }

    /** The member came to the end of what is shown. */
    fun loadOlder() {
        val shown = loader.page ?: return
        val last = shown.notes.lastOrNull() ?: return
        if (!shown.hasOlder || older?.isActive == true) return
        older = scope.launch {
            val answer = repository.notes(olderThan = last.at)
            loader.change { page ->
                when (answer) {
                    is DataResult.Failure -> page.copy(hasOlderFailed = true)
                    is DataResult.Success -> NotesPage(
                        (page.notes + answer.value.notifications).distinctBy { it.id },
                        answer.value.hasMore,
                    )
                }
            }
        }
    }

    /** The member opened [note], so it isn't new any more. */
    fun opened(note: NoteAnswer) {
        if (note.isRead) return
        loader.change { page -> page.copy(notes = page.notes.map { if (it.id == note.id) it.copy(isRead = true) else it }) }
        // A mark that isn't saved only shows "New" once more.
        scope.launch { repository.markNotesRead(listOf(note.id)) }
    }

    /** Mark as read: every note at once. */
    fun markAllRead() {
        scope.launch {
            when (repository.markNotesRead()) {
                is DataResult.Failure -> currentNotice.value = InboxNotice.NotMarked
                is DataResult.Success ->
                    loader.change { page -> page.copy(notes = page.notes.map { it.copy(isRead = true) }) }
            }
        }
    }

    private companion object {
        /** How many notes my_notifications() answers with. */
        const val NOTES_IN_A_PAGE = 30
    }
}

/** The chats, the newest first. */
class ChatsLoader(scope: CoroutineScope, signInState: Flow<SignInState>, repository: InboxRepository) {
    /** The page's loading rules and state. */
    val loader = PageLoader(scope, signInState) { isMember -> forMember(isMember) { repository.chats() } }

    /** A chat changed beside the list. A read that began before it would bring the old one, so it is dropped first. */
    fun reloadAfterChange() {
        loader.change { it }
        loader.refreshQuietly()
    }
}

/** What the member can do with a request. */
enum class RequestAnswer { Accept, Delete, NoThanks }

/** The requests that wait for an answer. */
class RequestsLoader(private val scope: CoroutineScope, signInState: Flow<SignInState>, private val repository: InboxRepository) {
    /** The page's loading rules and state. */
    val loader = PageLoader(scope, signInState) { isMember -> forMember(isMember) { repository.requests() } }

    private val currentNotice = MutableStateFlow<Pair<InboxNotice, ChatRow>?>(null)
    private var isSaving = false

    /** What happened and whose request it was, or null. */
    val notice: StateFlow<Pair<InboxNotice, ChatRow>?> = currentNotice.asStateFlow()

    /** The line was shown. */
    fun noticeShown() {
        currentNotice.value = null
    }

    /** Answers one request; it leaves the list once that is saved. */
    fun answer(request: ChatRow, answer: RequestAnswer) {
        // One at a time, so a double tap answers once.
        if (isSaving) return
        isSaving = true
        scope.launch {
            val saved = when (answer) {
                RequestAnswer.Accept -> repository.answerRequest(request.handle, shouldAccept = true)
                RequestAnswer.Delete -> repository.answerRequest(request.handle, shouldAccept = false)
                RequestAnswer.NoThanks -> repository.sayNoThanks(request.handle)
            }
            if (saved is DataResult.Success) loader.change { page -> page.filterNot { it.row.handle == request.handle } }
            currentNotice.value = noticeFor(saved, answer) to request
            isSaving = false
        }
    }

    private fun noticeFor(saved: DataResult<*>, answer: RequestAnswer): InboxNotice = when {
        saved is DataResult.Failure -> InboxNotice.NotSaved
        answer == RequestAnswer.Accept -> InboxNotice.RequestAccepted
        answer == RequestAnswer.Delete -> InboxNotice.RequestDeleted
        else -> InboxNotice.SaidNoThanks
    }
}

/** Keeps both lists of the Inbox while the phone turns. */
class InboxViewModel(backend: GhemotocBackend) : ViewModel() {
    private val repository = InboxRepository(backend.calls)

    /** The notifications. */
    val notes = NotesLoader(viewModelScope, backend.session.signInState, repository)

    /** The chats. */
    val chats = ChatsLoader(viewModelScope, backend.session.signInState, repository)
}

/** Keeps the requests while the phone turns. */
class RequestsViewModel(backend: GhemotocBackend) : ViewModel() {
    /** The requests. */
    val requests = RequestsLoader(viewModelScope, backend.session.signInState, InboxRepository(backend.calls))
}

/** Keeps the people of the New chat window while the phone turns. */
class NewChatViewModel(backend: GhemotocBackend) : ViewModel() {
    private val repository = InboxRepository(backend.calls)

    /** The people the member can write to. */
    val people = PageLoader(viewModelScope, backend.session.signInState) { isMember ->
        forMember(isMember) { repository.newChatPeople() }
    }

    /** Who has the typed username [handle], or null when the member can't write to them. */
    suspend fun find(handle: String): ChatPersonAnswer? = repository.personToWrite(handle)
}
