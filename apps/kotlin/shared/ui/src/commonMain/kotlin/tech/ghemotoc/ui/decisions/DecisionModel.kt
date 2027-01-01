/*
 * One decision and the appeal being written against it (S1-E16-37).
 * Who calls it: DecisionScreen. DecisionModelTest covers it.
 * What it calls next: StatementRepository.
 */
package tech.ghemotoc.ui.decisions

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.data.APPEAL_MAX_LENGTH
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.waitMinutes
import tech.ghemotoc.ui.library.LibraryPageLoader

/** What keeps an appeal from going out. */
sealed interface AppealProblem {
    /** The field is empty. */
    data object NoExplanation : AppealProblem

    /** An appeal is open already, or the six months are over. */
    data object Refused : AppealProblem

    /** The decision isn't on this account. */
    data object NotFound : AppealProblem

    /** Too many in an hour. @property minutes until the next one, or null when the database didn't say. */
    data class TooMany(val minutes: Int?) : AppealProblem

    /** No answer came. */
    data object Unreachable : AppealProblem
}

/** The window's field. */
data class AppealState(
    val isOpen: Boolean = false,
    val explanation: String = "",
    val isSending: Boolean = false,
    val problem: AppealProblem? = null,
)

/** Keeps the page and what is typed while the phone turns, and after the window was swiped away by accident. */
class DecisionViewModel(backend: GhemotocBackend, reference: String) : ViewModel() {
    /** The steps. */
    val model = DecisionModel(viewModelScope, backend, reference)
}

/** The steps of the page. @param reference the decision's name. */
class DecisionModel(
    private val scope: CoroutineScope,
    private val backend: GhemotocBackend,
    private val reference: String,
) {
    /** The decision. */
    val loader = LibraryPageLoader(scope, backend.session.signInState) { backend.statements.decision(reference) }

    private val current = MutableStateFlow(AppealState())

    /** What the window draws. */
    val appeal: StateFlow<AppealState> = current.asStateFlow()

    /** The member wants to appeal. */
    fun openAppeal() = current.update { it.copy(isOpen = true) }

    /** The window goes; what was typed stays. */
    fun closeAppeal() = current.update { it.copy(isOpen = false, problem = null) }

    /** The member typed. */
    fun write(text: String) = current.update {
        if (it.isSending) it else it.copy(explanation = text.take(APPEAL_MAX_LENGTH), problem = null)
    }

    /** Sends the appeal once, then reads the decision again: it says now that the appeal waits. */
    fun send() {
        val state = current.value
        if (state.isSending) return
        if (state.explanation.isBlank()) {
            current.value = state.copy(problem = AppealProblem.NoExplanation)
            return
        }
        current.value = state.copy(isSending = true, problem = null)
        scope.launch {
            when (val answer = backend.statements.appeal(reference, state.explanation)) {
                is DataResult.Failure -> current.update { it.copy(isSending = false, problem = appealProblemFor(answer)) }
                is DataResult.Success -> {
                    current.value = AppealState()
                    loader.reloadAfterChange()
                }
            }
        }
    }
}

/** What a failed call means to the member. */
internal fun appealProblemFor(failure: DataResult.Failure): AppealProblem = when (failure.problem) {
    DataProblem.TooMany -> AppealProblem.TooMany(waitMinutes(failure.hint))
    DataProblem.Refused, DataProblem.NotAllowed -> AppealProblem.Refused
    DataProblem.NotFound -> AppealProblem.NotFound
    else -> AppealProblem.Unreachable
}
