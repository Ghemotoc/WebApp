/*
 * Writing a new support request (S1-E16-22; story S1-E11-13 on the website).
 * Who calls it: AskForHelpWindow.
 * What it calls next: SupportRepository.ask().
 */
package tech.ghemotoc.ui.help

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.core.database.SupportTicketCategory
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.SUPPORT_MESSAGE_MAX_LENGTH
import tech.ghemotoc.data.SUPPORT_SUBJECT_MAX_LENGTH
import tech.ghemotoc.data.SupportRepository
import tech.ghemotoc.data.waitMinutes

/** What keeps a request from going out. */
sealed interface RequestProblem {
    /** A field is empty. */
    data object NoSubject : RequestProblem

    data object NoMessage : RequestProblem

    /** Too many in an hour. @property minutes until the next one, or null when the database didn't say. */
    data class TooMany(val minutes: Int?) : RequestProblem

    /** The database refused it. */
    data object Refused : RequestProblem

    /** No answer came. */
    data object Unreachable : RequestProblem
}

/** What a failed call means to the member. */
internal fun requestProblemFor(failure: DataResult.Failure): RequestProblem = when (failure.problem) {
    DataProblem.TooMany -> RequestProblem.TooMany(waitMinutes(failure.hint))
    DataProblem.Refused, DataProblem.NotAllowed, DataProblem.NotFound -> RequestProblem.Refused
    else -> RequestProblem.Unreachable
}

/**
 * The window's fields.
 *
 * @property sentNumber the number of the request once it is sent.
 */
data class AskForHelpState(
    val category: SupportTicketCategory = SupportTicketCategory.ACCOUNT,
    val subject: String = "",
    val message: String = "",
    val isSending: Boolean = false,
    val problem: RequestProblem? = null,
    val sentNumber: Int? = null,
)

/** Keeps what is typed while the phone turns, and after the window was swiped away by accident. */
class AskForHelpModel(private val support: SupportRepository) : ViewModel() {
    private val current = MutableStateFlow(AskForHelpState())

    /** What the window draws. */
    val state: StateFlow<AskForHelpState> = current.asStateFlow()

    /** Another topic. */
    fun pick(category: SupportTicketCategory) = change { it.copy(category = category) }

    /** The subject, never longer than the database takes. */
    fun writeSubject(subject: String) = change { it.copy(subject = subject.take(SUPPORT_SUBJECT_MAX_LENGTH), problem = null) }

    /** The message, never longer than the database takes. */
    fun writeMessage(message: String) = change { it.copy(message = message.take(SUPPORT_MESSAGE_MAX_LENGTH), problem = null) }

    /** Checks both fields, then sends. A double tap sends once. */
    fun send() {
        val state = current.value
        if (state.isSending) return
        val missing = when {
            state.subject.isBlank() -> RequestProblem.NoSubject
            state.message.isBlank() -> RequestProblem.NoMessage
            else -> null
        }
        if (missing != null) {
            current.value = state.copy(problem = missing)
            return
        }
        current.value = state.copy(isSending = true, problem = null)
        viewModelScope.launch {
            current.value = when (val answer = support.ask(state.category, state.subject, state.message)) {
                is DataResult.Failure -> state.copy(problem = requestProblemFor(answer))
                is DataResult.Success -> AskForHelpState(sentNumber = answer.value)
            }
        }
    }

    /** The screen went on to the sent request, so the next one starts empty. */
    fun sentShown() = current.update { it.copy(sentNumber = null) }

    /** What is on its way can't change. */
    private fun change(edit: (AskForHelpState) -> AskForHelpState) = current.update { if (it.isSending) it else edit(it) }
}
