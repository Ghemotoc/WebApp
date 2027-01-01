/*
 * Appealing a decision: a window with one field (S1-E16-37, board W05c; DSA art. 20; story S1-E10-07 on the website).
 * Who calls it: DecisionScreen.
 * What it calls next: DecisionModel.send(). The decision's page then says that the appeal waits.
 */
package tech.ghemotoc.ui.decisions

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.statements__appeals__failures__not_found
import tech.ghemotoc.ui.resources.statements__appeals__failures__refused
import tech.ghemotoc.ui.resources.statements__appeals__failures__too_many
import tech.ghemotoc.ui.resources.statements__appeals__failures__unreachable
import tech.ghemotoc.ui.resources.statements__appeals__hint
import tech.ghemotoc.ui.resources.statements__appeals__how
import tech.ghemotoc.ui.resources.statements__appeals__label
import tech.ghemotoc.ui.resources.statements__appeals__missing
import tech.ghemotoc.ui.resources.statements__appeals__open_form
import tech.ghemotoc.ui.resources.statements__appeals__send
import tech.ghemotoc.ui.resources.statements__appeals__sending
import tech.ghemotoc.ui.signin.PageText

/** The limit counts appeals in an hour, so an hour is always long enough. */
private const val MINUTES_IN_AN_HOUR = 60

/** The window. */
@Composable
internal fun AppealWindow(state: AppealState, model: DecisionModel) {
    val isMissing = state.problem == AppealProblem.NoExplanation
    WindowPage(
        stringResource(Res.string.statements__appeals__open_form),
        model::closeAppeal,
        buttons = {
            val words = if (state.isSending) Res.string.statements__appeals__sending else Res.string.statements__appeals__send
            MainButton(stringResource(words), model::send, isResting = state.isSending)
        },
        problem = state.problem?.takeUnless { isMissing }?.let { wordsFor(it) },
    ) {
        PageText(stringResource(Res.string.statements__appeals__how))
        TextField(
            stringResource(Res.string.statements__appeals__label),
            state.explanation,
            model::write,
            problem = if (isMissing) stringResource(Res.string.statements__appeals__missing) else null,
            hint = stringResource(Res.string.statements__appeals__hint),
            minLines = 4,
            isLocked = state.isSending,
        )
    }
}

/** What went wrong, and what to do about it. */
@Composable
private fun wordsFor(problem: AppealProblem): String = when (problem) {
    AppealProblem.NoExplanation -> stringResource(Res.string.statements__appeals__missing)
    AppealProblem.Refused -> stringResource(Res.string.statements__appeals__failures__refused)
    AppealProblem.NotFound -> stringResource(Res.string.statements__appeals__failures__not_found)
    AppealProblem.Unreachable -> stringResource(Res.string.statements__appeals__failures__unreachable)
    is AppealProblem.TooMany ->
        stringResource(Res.string.statements__appeals__failures__too_many, (problem.minutes ?: MINUTES_IN_AN_HOUR).toString())
}
