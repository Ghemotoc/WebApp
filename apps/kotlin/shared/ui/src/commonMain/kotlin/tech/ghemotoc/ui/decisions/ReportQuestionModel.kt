/*
 * The questions moderators ask about a member's reports, and the answer being written (S1-E16-97;
 * the website's useMyReportQuestions, story S1-E10-08).
 * Who calls it: ReportQuestions. ReportQuestionModelTest covers it.
 * What it calls next: StatementRepository. The answer is sent and never logged (CLAUDE.md rule 12).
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
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.REPORT_ANSWER_MAX_LENGTH
import tech.ghemotoc.data.ReportQuestion
import tech.ghemotoc.ui.library.LibraryPageLoader

/** What keeps an answer from going out. */
enum class AnswerProblem {
    /** The field is empty. */
    Missing,

    /** The answer didn't arrive. */
    NotSent,
}

/**
 * The window and what came of it.
 *
 * @property question the one being answered, or null while the window is closed.
 * @property hasAnswered an answer went out while this page was open.
 */
data class AnswerState(
    val question: ReportQuestion? = null,
    val text: String = "",
    val isSending: Boolean = false,
    val problem: AnswerProblem? = null,
    val hasAnswered: Boolean = false,
)

/** Keeps the questions and what is typed while the phone turns. */
class ReportQuestionViewModel(backend: GhemotocBackend) : ViewModel() {
    /** The steps. */
    val model = ReportQuestionModel(viewModelScope, backend)
}

/** The steps. */
class ReportQuestionModel(private val scope: CoroutineScope, private val backend: GhemotocBackend) {
    /** The open questions. */
    val loader = LibraryPageLoader(scope, backend.session.signInState) { backend.statements.openQuestions() }

    private val current = MutableStateFlow(AnswerState())

    /** What the window draws. */
    val answer: StateFlow<AnswerState> = current.asStateFlow()

    /** What was typed for each question, by its ID, so that closing the window loses nothing. */
    private val typed = mutableMapOf<String, String>()

    /** The member wants to answer [question]. */
    fun open(question: ReportQuestion) =
        current.update { it.copy(question = question, text = typed[question.id].orEmpty(), problem = null) }

    /** The window goes; what was typed stays. */
    fun close() = current.update { it.copy(question = null, problem = null) }

    /** The member typed. */
    fun write(text: String) {
        val state = current.value
        val question = state.question ?: return
        if (state.isSending) return
        val kept = text.take(REPORT_ANSWER_MAX_LENGTH)
        typed[question.id] = kept
        current.value = state.copy(text = kept, problem = null)
    }

    /** Sends the answer once, then reads the questions again: this one is gone from them. */
    fun send() {
        val state = current.value
        val question = state.question ?: return
        if (state.isSending) return
        if (state.text.isBlank()) {
            current.value = state.copy(problem = AnswerProblem.Missing)
            return
        }
        current.value = state.copy(isSending = true, problem = null)
        scope.launch {
            when (backend.statements.answerQuestion(question.id, state.text)) {
                is DataResult.Failure -> current.update { it.copy(isSending = false, problem = AnswerProblem.NotSent) }
                is DataResult.Success -> {
                    typed.remove(question.id)
                    current.value = AnswerState(hasAnswered = true)
                    loader.update { questions -> questions.filter { it.id != question.id } }
                    loader.reloadAfterChange()
                }
            }
        }
    }
}
