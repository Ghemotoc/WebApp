/*
 * One chat: loading it, writing in it and leaving it (S1-E16-23).
 * Who calls it: ChatViewModel, one per screen, so leaving the screen stops the calls.
 * What it calls next: PageLoader for loading, InboxRepository for the calls.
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
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.state.PageLoader

/** Why a message didn't go, in the words of the website. @property minutes how long to wait, for TooMany. */
data class SendFailure(val reason: Reason, val minutes: Int? = null) {
    /** The reasons there are. */
    enum class Reason { Empty, NotTaking, Refused, NotFound, TooMany, Unreachable }
}

/**
 * What is typed and what became of it.
 *
 * @property hasLeft the chat is gone from the Inbox, so its page closes.
 */
data class ChatWriting(
    val text: String = "",
    val isSaving: Boolean = false,
    val failure: SendFailure? = null,
    val hasAnswerFailed: Boolean = false,
    val hasLeft: Boolean = false,
)

/** The longest message (send_message() refuses more). */
const val LONGEST_MESSAGE = 2000

/**
 * One chat.
 *
 * @param handle the other person's username.
 * @param draft keeps what is typed when the page closes.
 */
class ChatLoader(
    private val scope: CoroutineScope,
    signInState: Flow<SignInState>,
    private val repository: InboxRepository,
    private val handle: String,
    private val draft: MessageDraft = MessageDraft(KeptMessages(), { null }, handle),
) {
    /** The chat's loading rules and state. */
    val loader = PageLoader(scope, signInState) { isMember -> forMember(isMember) { readChat() } }

    private val currentWriting = MutableStateFlow(ChatWriting(text = draft.read().orEmpty()))
    private var lastSeen: String? = null

    /** The field and what became of the last change. */
    val writing: StateFlow<ChatWriting> = currentWriting.asStateFlow()

    /** Reads the chat and tells the database that the newest message was seen. */
    private suspend fun readChat(): DataResult<ChatAnswer> {
        val answer = repository.chat(handle)
        val newest = (answer as? DataResult.Success)?.value?.messages?.lastOrNull { !it.isFromMe }
        if (newest != null && newest.id != lastSeen) {
            lastSeen = newest.id
            scope.launch { repository.markChatRead(handle) }
        }
        return answer
    }

    /** The member typed. */
    fun type(text: String) {
        draft.keep(text)
        currentWriting.value = currentWriting.value.copy(text = text, failure = null)
    }

    /** The page is in front again: another page of the same chat may have changed or sent the words. */
    fun comeBack() {
        val kept = draft.read() ?: return
        if (!currentWriting.value.isSaving) currentWriting.value = currentWriting.value.copy(text = kept)
    }

    /** Sends what is typed. It stays in the field until it has gone. */
    fun send() {
        val text = currentWriting.value.text.trim()
        val problem = when {
            text.isEmpty() -> SendFailure.Reason.Empty
            text.length > LONGEST_MESSAGE -> SendFailure.Reason.Refused
            else -> null
        }
        if (problem != null) {
            currentWriting.value = currentWriting.value.copy(failure = SendFailure(problem))
            return
        }
        val typed = currentWriting.value.text
        save {
            // On its way: the chat opened again meanwhile must not offer to send it twice.
            draft.keep("")
            when (val answer = repository.send(handle, text)) {
                is DataResult.Failure -> {
                    draft.keep(typed)
                    currentWriting.value = currentWriting.value.copy(failure = failureFor(answer))
                }
                is DataResult.Success -> {
                    currentWriting.value = currentWriting.value.copy(text = "", failure = null)
                    readAgain()
                }
            }
        }
    }

    /** Answers the request this chat starts with. */
    fun answerRequest(answer: RequestAnswer) = save {
        val saved = when (answer) {
            RequestAnswer.Accept -> repository.answerRequest(handle, shouldAccept = true)
            RequestAnswer.Delete -> repository.answerRequest(handle, shouldAccept = false)
            RequestAnswer.NoThanks -> repository.sayNoThanks(handle)
        }
        when {
            saved is DataResult.Failure -> currentWriting.value = currentWriting.value.copy(hasAnswerFailed = true)
            answer == RequestAnswer.Accept -> readAgain()
            else -> currentWriting.value = currentWriting.value.copy(hasLeft = true)
        }
    }

    /** Takes the chat out of the Inbox. */
    fun deleteChat() = save {
        val isGone = repository.deleteChat(handle) is DataResult.Success
        currentWriting.value = currentWriting.value.copy(hasLeft = isGone, hasAnswerFailed = !isGone)
    }

    /** The question that didn't go through was closed. */
    fun forgetFailure() {
        currentWriting.value = currentWriting.value.copy(hasAnswerFailed = false)
    }

    /** A read that began before the change would bring the chat as it was, so it is dropped first. */
    private fun readAgain() {
        loader.change { it }
        loader.refreshQuietly()
    }

    /** Runs one change at a time, so a double tap sends once. */
    private fun save(change: suspend () -> Unit) {
        if (currentWriting.value.isSaving) return
        currentWriting.value = currentWriting.value.copy(isSaving = true, hasAnswerFailed = false)
        scope.launch {
            // A page that closes meanwhile doesn't stop it, or nobody would know whether it was saved.
            withContext(NonCancellable) { change() }
            currentWriting.value = currentWriting.value.copy(isSaving = false)
        }
    }
}

/** The words for a message that didn't go. The hint is "wait_minutes:12" for the hourly limit. */
fun failureFor(failure: DataResult.Failure): SendFailure = when (failure.problem) {
    DataProblem.NotAllowed -> SendFailure(SendFailure.Reason.NotTaking)
    DataProblem.Refused -> SendFailure(SendFailure.Reason.Refused)
    DataProblem.NotFound -> SendFailure(SendFailure.Reason.NotFound)
    DataProblem.TooMany -> SendFailure(
        SendFailure.Reason.TooMany,
        // Without a hint the longest wait is said, so nobody tries again too early.
        failure.hint?.substringAfter("wait_minutes:", "")?.toIntOrNull() ?: MINUTES_IN_AN_HOUR,
    )
    else -> SendFailure(SendFailure.Reason.Unreachable)
}

private const val MINUTES_IN_AN_HOUR = 60

/** Keeps a chat while the phone turns; what is typed in it outlives the page. */
class ChatViewModel(backend: GhemotocBackend, handle: String) : ViewModel() {
    private val draft = MessageDraft(keptMessages, { backend.session.accountKey }, handle)

    /** The chat. */
    val chat = ChatLoader(viewModelScope, backend.session.signInState, InboxRepository(backend.calls), handle, draft)
}
