/*
 * The Could not load state (board X40; APPS-ANDROID-8): shown in place of the part that failed
 * (a shelf, a list or a whole page), never as a pop-up, with Try again and, after three failed
 * tries in a row, Report a bug.
 * Who calls it: ScreenStateContent, or a screen that shows one failed part inline.
 * What it calls next: the generated texts (src/locales appStates.json, APPS-2b), the generated
 * icons and colours (APPS-2c) and Material 3 buttons, the platform's own controls.
 *
 * The rest of the screen keeps working: this only replaces the part that failed. Every control is
 * at least 48 dp tall (Material's minimum touch target; canvas skills review, 18 Dec 2026).
 */
package tech.ghemotoc.ui.state

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.heading
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStates__headingPage
import tech.ghemotoc.ui.resources.appStates__headingPart
import tech.ghemotoc.ui.resources.appStates__problems__notAllowed
import tech.ghemotoc.ui.resources.appStates__problems__notFound
import tech.ghemotoc.ui.resources.appStates__problems__offline
import tech.ghemotoc.ui.resources.appStates__problems__refused
import tech.ghemotoc.ui.resources.appStates__problems__serverError
import tech.ghemotoc.ui.resources.appStates__problems__signedOut
import tech.ghemotoc.ui.resources.appStates__problems__tooMany
import tech.ghemotoc.ui.resources.appStates__reportBug
import tech.ghemotoc.ui.resources.appStates__tryAgain
import tech.ghemotoc.ui.resources.common__notFound__heading
import tech.ghemotoc.ui.theme.GhemotocSpace

/**
 * The Could not load state.
 *
 * @param problem why the load failed, from the screen's ScreenState.Problem.
 * @param failedTries failed tries in a row (rememberFailedTries or the view model counts them);
 *   Report a bug appears from the third.
 * @param onTryAgain loads the part again; shown only when another try can help.
 * @param modifier where the state sits, in place of the part that failed.
 * @param wholePage true when the whole page failed (page heading); false for one part of a
 *   page, such as a shelf, which gets a smaller heading.
 * @param onReportBug opens Report a bug (Settings, Help); null hides the button until that screen
 *   exists.
 */
@Composable
fun CouldNotLoad(
    problem: DataProblem,
    failedTries: Int,
    onTryAgain: () -> Unit,
    modifier: Modifier = Modifier,
    wholePage: Boolean = true,
    onReportBug: (() -> Unit)? = null,
) {
    StartMessage(
        stringResource(headingFor(problem, wholePage)),
        problemText(problem),
        modifier.padding(top = GhemotocSpace.section),
        isWholePage = wholePage,
    ) {
        // The actions that can help with this problem.
        StateActions(problem, failedTries, onTryAgain, onReportBug)
    }
}

/** The heading: a page that is private or gone didn't fail, so it says that it isn't here, as on the website. */
private fun headingFor(problem: DataProblem, wholePage: Boolean): StringResource = when {
    !wholePage -> Res.string.appStates__headingPart
    problemLineFor(problem) == ProblemLine.NotFound -> Res.string.common__notFound__heading
    else -> Res.string.appStates__headingPage
}

/** Try again (main) and, after three failed tries, Report a bug (quiet), wrapping at large text. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun StateActions(problem: DataProblem, failedTries: Int, onTryAgain: () -> Unit, onReportBug: (() -> Unit)?) {
    val showsTryAgain = offersTryAgain(problem)
    val showsReportBug = onReportBug != null && offersReportBug(problem, failedTries)
    if (!showsTryAgain && !showsReportBug) return
    FlowRow(
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
    ) {
        if (showsTryAgain) MainButton(stringResource(Res.string.appStates__tryAgain), onTryAgain)
        if (showsReportBug && onReportBug != null) QuietButton(stringResource(Res.string.appStates__reportBug), onReportBug)
    }
}

/** The line of words for [problem], in the reader's language. */
@Composable
private fun problemText(problem: DataProblem): String =
    when (problemLineFor(problem)) {
        ProblemLine.Offline -> stringResource(Res.string.appStates__problems__offline)
        ProblemLine.SignedOut -> stringResource(Res.string.appStates__problems__signedOut)
        ProblemLine.NotAllowed -> stringResource(Res.string.appStates__problems__notAllowed)
        ProblemLine.NotFound -> stringResource(Res.string.appStates__problems__notFound)
        ProblemLine.Refused -> stringResource(Res.string.appStates__problems__refused, GhemotocBrand.productName)
        ProblemLine.TooMany -> stringResource(Res.string.appStates__problems__tooMany)
        ProblemLine.ServerError -> stringResource(Res.string.appStates__problems__serverError, GhemotocBrand.productName)
    }
