/*
 * "One thing before posting": the date of birth of a member who joined with a year, and the email
 * that isn't confirmed yet (S1-E16-37; layout of board H04, words of the website's H17, story DOB-1b).
 * Who calls it: RouteScreen, for AppRoute.FinishAccount: from Home's box and the Write tab.
 * What it calls next: FinishAccountModel. "Keep reading" and a finished page go back.
 */
package tech.ghemotoc.ui.finishaccount

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AccountGaps
import tech.ghemotoc.data.BirthDateRefusal
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.FormPage
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.SmallLine
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__setup__saving
import tech.ghemotoc.ui.resources.auth__finishAccount__birthDateDone
import tech.ghemotoc.ui.resources.auth__finishAccount__email__done
import tech.ghemotoc.ui.resources.auth__finishAccount__email__failed
import tech.ghemotoc.ui.resources.auth__finishAccount__email__heading
import tech.ghemotoc.ui.resources.auth__finishAccount__email__sendAgain
import tech.ghemotoc.ui.resources.auth__finishAccount__email__sent
import tech.ghemotoc.ui.resources.auth__finishAccount__email__sentTo
import tech.ghemotoc.ui.resources.auth__finishAccount__email__wait
import tech.ghemotoc.ui.resources.auth__finishAccount__headingOne
import tech.ghemotoc.ui.resources.auth__finishAccount__headingTwo
import tech.ghemotoc.ui.resources.auth__finishAccount__intro
import tech.ghemotoc.ui.resources.auth__finishAccount__keepReading
import tech.ghemotoc.ui.resources.auth__finishAccount__problems__already_set
import tech.ghemotoc.ui.resources.auth__finishAccount__problems__birth_year_fixed
import tech.ghemotoc.ui.resources.auth__finishAccount__problems__not_a_past_day
import tech.ghemotoc.ui.resources.auth__finishAccount__problems__other
import tech.ghemotoc.ui.resources.auth__finishAccount__save
import tech.ghemotoc.ui.resources.auth__signUp__birthDate__falseDate
import tech.ghemotoc.ui.resources.auth__signUp__birthDate__label
import tech.ghemotoc.ui.resources.auth__signUp__birthDate__tooltip
import tech.ghemotoc.ui.resources.auth__signUp__errors__birthDateInvalid
import tech.ghemotoc.ui.resources.auth__signUp__errors__birthDateMissing
import tech.ghemotoc.ui.signin.BirthDateFields
import tech.ghemotoc.ui.signin.BusyButton
import tech.ghemotoc.ui.signin.JoinFocus
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.signin.JoinProblem
import tech.ghemotoc.ui.signin.LinkLine
import tech.ghemotoc.ui.signin.SendAgainButton
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.collectTyped
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun FinishAccountScreen(modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val leave = LocalAppNavigator.current::back
    val model = viewModel(key = "finish-account") { FinishAccountViewModel(backend) }.model
    val page by model.loader.state.collectAsStateWithLifecycle()
    val state by model.state.collectTyped()
    // The link in the email may have been pressed while the app was away.
    LifecycleResumeEffect(model) {
        model.loader.refreshQuietly()
        onPauseOrDispose { }
    }
    LaunchedEffect(state.isDone) { if (state.isDone) leave() }
    val gaps = (page as? ScreenState.Ready)?.value
    val hasTwo = gaps != null && gaps.needsEmail && gaps.needsBirthDate
    val title = stringResource(if (hasTwo) Res.string.auth__finishAccount__headingTwo else Res.string.auth__finishAccount__headingOne)
    FormPage(title, modifier, line = stringResource(Res.string.auth__finishAccount__intro)) {
        when (val now = page) {
            is ScreenState.Ready -> StepsLeft(now.value, state, model, onLeave = leave)
            is ScreenState.Problem -> when (now.problem) {
                DataProblem.SignedOut -> JoinOrLogIn()
                else -> CouldNotLoad(now.problem, rememberFailedTries(now), model.loader::tryAgain)
            }
            else -> LoadingPlaceholder(pageName = title) { }
        }
    }
}

/** What is missing, the button and the way back to reading. */
@Composable
private fun StepsLeft(gaps: AccountGaps, state: FinishAccountState, model: FinishAccountModel, onLeave: () -> Unit) {
    if (gaps.needsEmail) EmailStep(gaps.email, state, model)
    when {
        gaps.needsBirthDate -> {
            BirthDateStep(state, model)
            state.refusal?.let { ProblemLine(stringResource(wordsFor(it))) }
            BusyButton(Res.string.auth__finishAccount__save, Res.string.account__setup__saving, state.isSaving, model::save)
        }
        state.hasSavedDate -> SaidLine(stringResource(Res.string.auth__finishAccount__birthDateDone))
        // Both are there: the page was open while the last one arrived.
        !gaps.isOpen -> SaidLine(stringResource(Res.string.auth__finishAccount__email__done))
    }
    LinkLine { LinkButton(stringResource(Res.string.auth__finishAccount__keepReading), onLeave) }
}

/** Where the link went, and the way to have it once more. */
@Composable
private fun EmailStep(email: String, state: FinishAccountState, model: FinishAccountModel) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        StepName(Res.string.auth__finishAccount__email__heading)
        HintLine(stringResource(Res.string.auth__finishAccount__email__sentTo, email))
        val again = stringResource(Res.string.auth__finishAccount__email__sendAgain)
        SendAgainButton(again, state.canSendAgainAt, state.isSendingEmail) { model.sendAgain(email) }
        when (state.emailAnswer) {
            null -> Unit
            EmailAnswer.Sent -> SaidLine(stringResource(Res.string.auth__finishAccount__email__sent))
            EmailAnswer.TooSoon -> SaidLine(stringResource(Res.string.auth__finishAccount__email__wait))
            EmailAnswer.Failed -> ProblemLine(stringResource(Res.string.auth__finishAccount__email__failed))
        }
    }
}

/** The boxes and why the date is asked, as at joining. */
@Composable
private fun BirthDateStep(state: FinishAccountState, model: FinishAccountModel) {
    val focus = remember { JoinFocus() }
    LaunchedEffect(state.problemRound) {
        if (state.problemRound > 0) state.problems.keys.minOrNull()?.let { focus.of(it).requestFocus() }
    }
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.labelToField)) {
        StepName(Res.string.auth__signUp__birthDate__label)
        val problem = when (state.problems.values.firstOrNull()) {
            null -> null
            JoinProblem.BirthDateMissing -> stringResource(Res.string.auth__signUp__errors__birthDateMissing)
            else -> stringResource(Res.string.auth__signUp__errors__birthDateInvalid)
        }
        BirthDateFields(state.form, focus, problem, model::change)
        if (problem != null) ProblemLine(problem)
        val why = stringResource(Res.string.auth__signUp__birthDate__tooltip)
        HintLine("$why ${stringResource(Res.string.auth__signUp__birthDate__falseDate)}")
    }
}

/** The name over a step. */
@Composable
private fun StepName(name: StringResource) = Text(
    stringResource(name),
    Modifier.semantics { heading() },
    style = GhemotocText.label,
    color = GhemotocTokens.colors.heading,
)

/** Something that just happened; screen readers say it. */
@Composable
private fun SaidLine(text: String) = SmallLine(text, Modifier.semantics { liveRegion = LiveRegionMode.Polite })

/** Why the date wasn't saved. */
private fun wordsFor(refusal: BirthDateRefusal): StringResource = when (refusal) {
    BirthDateRefusal.AlreadySet -> Res.string.auth__finishAccount__problems__already_set
    BirthDateRefusal.NotAPastDay -> Res.string.auth__finishAccount__problems__not_a_past_day
    BirthDateRefusal.OtherYear -> Res.string.auth__finishAccount__problems__birth_year_fixed
    BirthDateRefusal.Failed -> Res.string.auth__finishAccount__problems__other
}
