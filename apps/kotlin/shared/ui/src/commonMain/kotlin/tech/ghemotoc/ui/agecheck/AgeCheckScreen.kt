/*
 * The age check, for the countries whose law asks for one (S1-E16-21; boards H09 and H10).
 * Who calls it: RouteScreen, for AppRoute.AgeCheck: from Home, the Write tab and the question in
 * front of a work for adults. Back returns there, so the member is at the same story afterwards.
 * What it calls next: AgeCheckViewModel, AgeCheckPage for Didit's own page, and the website's page
 * for sending a document.
 *
 * The app never sees the photo and never decides who needs a check.
 */
package tech.ghemotoc.ui.agecheck

import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.withStyle
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.api.AgeCheckFailure
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.FormPage
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.MessagePage
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.platform.AgeCheckPage
import tech.ghemotoc.ui.platform.AgeCheckPageEvents
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__ageCheck__confirmed
import tech.ghemotoc.ui.resources.account__ageCheck__continue
import tech.ghemotoc.ui.resources.account__ageCheck__errors__signed_out
import tech.ghemotoc.ui.resources.account__ageCheck__errors__unavailable
import tech.ghemotoc.ui.resources.account__ageCheck__errors__unreachable
import tech.ghemotoc.ui.resources.account__ageCheck__heading
import tech.ghemotoc.ui.resources.account__ageCheck__keptBody
import tech.ghemotoc.ui.resources.account__ageCheck__keptLabel
import tech.ghemotoc.ui.resources.account__ageCheck__manual__ask
import tech.ghemotoc.ui.resources.appSignIn__ageCheck__manualReply
import tech.ghemotoc.ui.resources.account__ageCheck__manual__openBody
import tech.ghemotoc.ui.resources.account__ageCheck__manual__openTitle
import tech.ghemotoc.ui.resources.account__ageCheck__nothingToDo
import tech.ghemotoc.ui.resources.account__ageCheck__photoDeleted
import tech.ghemotoc.ui.resources.account__ageCheck__readOnly
import tech.ghemotoc.ui.resources.account__ageCheck__results__13_or_over
import tech.ghemotoc.ui.resources.account__ageCheck__results__18_or_over
import tech.ghemotoc.ui.resources.account__ageCheck__return__checkingBody
import tech.ghemotoc.ui.resources.account__ageCheck__return__checkingHeading
import tech.ghemotoc.ui.resources.account__ageCheck__return__failedBody
import tech.ghemotoc.ui.resources.account__ageCheck__return__failedHeading
import tech.ghemotoc.ui.resources.account__ageCheck__return__notFinishedBody
import tech.ghemotoc.ui.resources.account__ageCheck__return__notFinishedHeading
import tech.ghemotoc.ui.resources.account__ageCheck__return__startAgain
import tech.ghemotoc.ui.resources.account__ageCheck__return__tryAgain
import tech.ghemotoc.ui.resources.account__ageCheck__selfieBody
import tech.ghemotoc.ui.resources.account__ageCheck__start
import tech.ghemotoc.ui.resources.account__ageCheck__starting
import tech.ghemotoc.ui.resources.ageProof__needed__heading
import tech.ghemotoc.ui.resources.ageProof__needed__nextText
import tech.ghemotoc.ui.resources.ageProof__needed__readOnly
import tech.ghemotoc.ui.resources.ageProof__needed__readOnlySend
import tech.ghemotoc.ui.resources.ageProof__needed__readOnlyUntil
import tech.ghemotoc.ui.resources.ageProof__needed__refusedTitle
import tech.ghemotoc.ui.resources.ageProof__needed__result
import tech.ghemotoc.ui.resources.ageProof__needed__send
import tech.ghemotoc.ui.resources.ageProof__needed__sendAnother
import tech.ghemotoc.ui.resources.ageProof__sent__receivedText
import tech.ghemotoc.ui.resources.ageProof__sent__receivedTitle
import tech.ghemotoc.ui.resources.appSignIn__ageCheck__checkAgain
import tech.ghemotoc.ui.resources.appSignIn__ageCheck__stillBody
import tech.ghemotoc.ui.resources.appSignIn__ageCheck__stillHeading
import tech.ghemotoc.ui.signin.BusyButton
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The website's pages for a check by a person and for a document. */
private const val CHECK_ADDRESS = "${GhemotocBrand.siteUrl}/age-check"
private const val PROOF_ADDRESS = "$CHECK_ADDRESS/proof"

/** The screen. @param modifier size and padding from the frame. */
@Composable
fun AgeCheckScreen(modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val flow = viewModel(key = "age-check") { AgeCheckViewModel(backend) }.flow
    val state by flow.state.collectAsStateWithLifecycle()

    // Opening the screen and coming back to the app both ask the database how the check stands.
    LifecycleResumeEffect(flow) {
        flow.look()
        onPauseOrDispose { }
    }
    AgeCheckPage(state.pageToOpen, AgeCheckPageEvents(flow::pageOpened, flow::look, flow::pageFailed))

    when (val step = state.step) {
        ScreenState.Loading, ScreenState.Empty -> LoadingAgeCheck(modifier)
        is ScreenState.Problem -> FormPage(stringResource(Res.string.account__ageCheck__heading), modifier, startsLower = true) {
            CouldNotLoad(step.problem, rememberFailedTries(step), flow::tryAgain)
        }
        is ScreenState.Ready -> StepPage(step.value, state, flow, modifier)
    }
}

/** The title alone; the question is answered in a moment. */
@Composable
private fun LoadingAgeCheck(modifier: Modifier) = FormPage(stringResource(Res.string.account__ageCheck__heading), modifier, startsLower = true) {}

/** The page for [step]. */
@Composable
private fun StepPage(step: AgeCheckStep, state: AgeCheckState, flow: AgeCheckFlow, modifier: Modifier) {
    val leave = LocalAppNavigator.current::back
    when (step) {
        AgeCheckStep.Ask -> AskPage(state, flow::start, modifier)
        AgeCheckStep.Checking -> MessagePage(
            stringResource(Res.string.account__ageCheck__return__checkingHeading),
            modifier,
            stringResource(Res.string.account__ageCheck__return__checkingBody),
        )
        is AgeCheckStep.StillChecking -> StillCheckingPage(step, state, flow, modifier)
        is AgeCheckStep.Confirmed -> ConfirmedPage(step, modifier, leave)
        AgeCheckStep.NotFinished -> MessagePage(
            stringResource(Res.string.account__ageCheck__return__notFinishedHeading),
            modifier,
            stringResource(Res.string.account__ageCheck__return__notFinishedBody),
        ) { StartButton(Res.string.account__ageCheck__return__startAgain, state, flow::start) }
        is AgeCheckStep.Failed -> FailedPage(step, state, flow, modifier)
        is AgeCheckStep.ProofNeeded -> ProofPage(step, modifier)
        AgeCheckStep.ProofReceived -> MessagePage(
            stringResource(Res.string.ageProof__sent__receivedTitle),
            modifier,
            stringResource(Res.string.ageProof__sent__receivedText),
        ) { ContinueButton(leave) }
        AgeCheckStep.WithPerson -> MessagePage(
            stringResource(Res.string.account__ageCheck__manual__openTitle),
            modifier,
            stringResource(Res.string.account__ageCheck__manual__openBody),
        ) { ContinueButton(leave) }
        AgeCheckStep.NothingToDo -> MessagePage(stringResource(Res.string.account__ageCheck__nothingToDo), modifier) { ContinueButton(leave) }
    }
}

/** What happens, what is kept, and the way to Didit (board H09). */
@Composable
private fun AskPage(state: AgeCheckState, onStart: () -> Unit, modifier: Modifier) =
    FormPage(
        stringResource(Res.string.account__ageCheck__heading),
        modifier,
        line = stringResource(Res.string.account__ageCheck__selfieBody),
        startsLower = true,
    ) {
        val label = stringResource(Res.string.account__ageCheck__keptLabel)
        val kept = stringResource(Res.string.account__ageCheck__keptBody)
        val text = buildAnnotatedString {
            withStyle(SpanStyle(fontWeight = FontWeight.SemiBold)) { append(label) }
            append(" $kept")
        }
        Text(text, style = GhemotocText.body, color = GhemotocTokens.colors.body)
        PageText(stringResource(Res.string.account__ageCheck__readOnly))
        StartButton(Res.string.account__ageCheck__start, state, onStart)
    }

/** The minute is over: the check goes on without the member. */
@Composable
private fun StillCheckingPage(step: AgeCheckStep.StillChecking, state: AgeCheckState, flow: AgeCheckFlow, modifier: Modifier) =
    MessagePage(
        stringResource(Res.string.appSignIn__ageCheck__stillHeading),
        modifier,
        stringResource(Res.string.appSignIn__ageCheck__stillBody),
    ) {
        ButtonGroup(isStacked = true) {
            MainButton(stringResource(Res.string.appSignIn__ageCheck__checkAgain), flow::look)
            if (step.canStart) {
                QuietButton(stringResource(Res.string.account__ageCheck__return__startAgain), flow::start, isResting = state.isBusy)
            }
        }
        StartProblem(state.refusal)
    }

/** The age is confirmed (board H10). */
@Composable
private fun ConfirmedPage(step: AgeCheckStep.Confirmed, modifier: Modifier, onContinue: () -> Unit) {
    val result = if (step.isAdult) Res.string.account__ageCheck__results__18_or_over else Res.string.account__ageCheck__results__13_or_over
    MessagePage(
        stringResource(Res.string.account__ageCheck__confirmed, stringResource(result)),
        modifier,
        stringResource(Res.string.account__ageCheck__photoDeleted),
    ) { ContinueButton(onContinue) }
}

/** No clear result: another try, or a person looks at it. */
@Composable
private fun FailedPage(step: AgeCheckStep.Failed, state: AgeCheckState, flow: AgeCheckFlow, modifier: Modifier) {
    val browser = LocalUriHandler.current
    MessagePage(
        stringResource(Res.string.account__ageCheck__return__failedHeading),
        modifier,
        stringResource(Res.string.account__ageCheck__return__failedBody),
        note = if (step.canAskPerson) stringResource(Res.string.appSignIn__ageCheck__manualReply) else null,
    ) {
        StartButton(Res.string.account__ageCheck__return__tryAgain, state, flow::start)
        if (step.canAskPerson) {
            LinkButton(stringResource(Res.string.account__ageCheck__manual__ask), { browser.openUri(CHECK_ADDRESS) })
        }
    }
}

/** One document settles it; the website takes the file, which the app never holds. */
@Composable
private fun ProofPage(step: AgeCheckStep.ProofNeeded, modifier: Modifier) {
    val browser = LocalUriHandler.current
    val isRefused = step.refusal != null
    MessagePage(
        stringResource(if (isRefused) Res.string.ageProof__needed__refusedTitle else Res.string.ageProof__needed__heading),
        modifier,
        step.refusal ?: "${stringResource(Res.string.ageProof__needed__result)} ${stringResource(Res.string.ageProof__needed__nextText)}",
        note = stringResource(
            when {
                isRefused -> Res.string.ageProof__needed__readOnly
                step.isDeletedWithout -> Res.string.ageProof__needed__readOnlySend
                else -> Res.string.ageProof__needed__readOnlyUntil
            },
        ),
    ) {
        val words = if (isRefused) Res.string.ageProof__needed__sendAnother else Res.string.ageProof__needed__send
        ButtonGroup { MainButton(stringResource(words), { browser.openUri(PROOF_ADDRESS) }) }
    }
}

/** The way to Didit's page, and why it didn't open. */
@Composable
private fun StartButton(text: StringResource, state: AgeCheckState, onStart: () -> Unit) {
    StartProblem(state.refusal)
    BusyButton(text, Res.string.account__ageCheck__starting, state.isBusy, onStart)
}

/** Why no check started, or nothing. */
@Composable
private fun StartProblem(refusal: AgeCheckFailure.Error?) {
    val words = when (refusal) {
        null, AgeCheckFailure.Error.NOT_NEEDED -> return
        AgeCheckFailure.Error.SIGNED_OUT -> Res.string.account__ageCheck__errors__signed_out
        AgeCheckFailure.Error.UNAVAILABLE -> Res.string.account__ageCheck__errors__unavailable
        AgeCheckFailure.Error.UNREACHABLE -> Res.string.account__ageCheck__errors__unreachable
    }
    ProblemLine(stringResource(words))
}

/** Back to the screen the check was opened from. */
@Composable
private fun ContinueButton(onContinue: () -> Unit) =
    ButtonGroup { MainButton(stringResource(Res.string.account__ageCheck__continue), onContinue) }
