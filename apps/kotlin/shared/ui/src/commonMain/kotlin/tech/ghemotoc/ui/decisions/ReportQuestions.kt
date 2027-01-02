/*
 * "Questions about reports": a moderator asked for more about a report the member sent, and the
 * member answers here, once (S1-E16-97; the website's ReportQuestionsSection, story S1-E10-08).
 * Almost nobody has a question, so nothing is drawn without one.
 * Who calls it: SettingsScreen, as its first group like on the website, and ReportsScreen.
 * What it calls next: ReportQuestionModel. The moderator is never named.
 */
package tech.ghemotoc.ui.decisions

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.ReportReason
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ReportQuestion
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.ForwardArrow
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RefreshOnReturn
import tech.ghemotoc.ui.reporting.labelFor
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.reporting__questions__about
import tech.ghemotoc.ui.resources.reporting__questions__answer
import tech.ghemotoc.ui.resources.reporting__questions__answerFailed
import tech.ghemotoc.ui.resources.reporting__questions__heading
import tech.ghemotoc.ui.resources.reporting__questions__intro
import tech.ghemotoc.ui.resources.reporting__questions__loadFailed
import tech.ghemotoc.ui.resources.reporting__questions__missing
import tech.ghemotoc.ui.resources.reporting__questions__send
import tech.ghemotoc.ui.resources.reporting__questions__thanks
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.state.collectTyped
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** A list shows the start of a question; the window has all of it. */
private const val LINES_IN_THE_LIST = 2

/** The group and its window, or nothing. */
@Composable
internal fun ReportQuestions() {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "report-questions") { ReportQuestionViewModel(backend) }.model
    val state by model.loader.state.collectAsStateWithLifecycle()
    val answer by model.answer.collectTyped()
    RefreshOnReturn(model.loader)
    val questions = (state as? ScreenState.Ready)?.value.orEmpty()
    when {
        questions.isNotEmpty() || answer.hasAnswered -> QuestionGroup(questions, answer.hasAnswered, model::open)
        couldNotLoad(state) -> ProblemLine(stringResource(Res.string.reporting__questions__loadFailed))
    }
    answer.question?.let { AnswerWindow(it, answer, model) }
}

/** True when the questions couldn't be read. Without a connection or an account there is nothing to add to what the page says. */
private fun couldNotLoad(state: ScreenState<*>): Boolean =
    state is ScreenState.Problem && state.problem != DataProblem.Offline && state.problem != DataProblem.SignedOut

/** The questions, and "Thanks" after an answer, which a screen reader reads out. */
@Composable
private fun QuestionGroup(questions: List<ReportQuestion>, hasAnswered: Boolean, onOpen: (ReportQuestion) -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        SettingsGroup(stringResource(Res.string.reporting__questions__heading)) {
            questions.forEach { question ->
                row {
                    ListRow(
                        aboutReport(question),
                        question.question,
                        titleLook(linesUnder = LINES_IN_THE_LIST),
                        onOpen = { onOpen(question) },
                        after = { if (!hasLargeText()) ForwardArrow() },
                    )
                }
            }
        }
        if (hasAnswered) {
            Text(
                stringResource(Res.string.reporting__questions__thanks),
                Modifier.semantics { liveRegion = LiveRegionMode.Polite },
                style = GhemotocText.body,
                color = GhemotocTokens.colors.body,
            )
        }
    }
}

/** The question in full and a field for the answer. */
@Composable
private fun AnswerWindow(question: ReportQuestion, state: AnswerState, model: ReportQuestionModel) {
    WindowPage(
        stringResource(Res.string.reporting__questions__heading),
        model::close,
        buttons = { MainButton(stringResource(Res.string.reporting__questions__send), model::send, isResting = state.isSending) },
        problem = stringResource(Res.string.reporting__questions__answerFailed).takeIf { state.problem == AnswerProblem.NotSent },
    ) {
        HintLine(aboutReport(question))
        PageText(question.question)
        TextField(
            stringResource(Res.string.reporting__questions__answer),
            state.text,
            model::write,
            problem = stringResource(Res.string.reporting__questions__missing).takeIf { state.problem == AnswerProblem.Missing },
            hint = stringResource(Res.string.reporting__questions__intro),
            minLines = 4,
            isLocked = state.isSending,
        )
    }
}

/** "About report R-000031 (Spam or ads)". A reason added later gets the word for "other". */
@Composable
private fun aboutReport(question: ReportQuestion): String {
    val reason = ReportReason.entries.firstOrNull { it.name.equals(question.reason, ignoreCase = true) } ?: ReportReason.OTHER
    return stringResource(Res.string.reporting__questions__about, question.reportReference, stringResource(labelFor(reason)))
}
