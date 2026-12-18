/*
 * The Could not load state (board X40; APPS-ANDROID-8): shown in place of the part that failed
 * (a shelf, a list or a whole page), never as a pop-up, with Try again and, after three failed
 * tries in a row, Report a bug.
 * Who calls it: ScreenStateContent, or a screen that shows one failed part inline.
 * What it calls next: the generated texts (common.json screenState, APPS-2b), the generated
 * icons and colours (APPS-2c) and Material 3 buttons, the platform's own controls.
 *
 * The rest of the screen keeps working: this only replaces the part that failed. Every control is
 * at least 48 dp tall (Material's minimum touch target; canvas skills review, 18 Dec 2026).
 */
package tech.ghemotoc.ui.state

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.common__screenState__headingPage
import tech.ghemotoc.ui.resources.common__screenState__headingPart
import tech.ghemotoc.ui.resources.common__screenState__problems__notAllowed
import tech.ghemotoc.ui.resources.common__screenState__problems__notFound
import tech.ghemotoc.ui.resources.common__screenState__problems__offline
import tech.ghemotoc.ui.resources.common__screenState__problems__refused
import tech.ghemotoc.ui.resources.common__screenState__problems__serverError
import tech.ghemotoc.ui.resources.common__screenState__problems__signedOut
import tech.ghemotoc.ui.resources.common__screenState__problems__tooMany
import tech.ghemotoc.ui.resources.common__screenState__reportBug
import tech.ghemotoc.ui.resources.common__screenState__tryAgain
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.LocalGhemotocColors

/** Material's minimum touch target, used for every button here. */
private val TouchTarget = 48.dp

/**
 * The Could not load state.
 *
 * @param problem why the load failed, from the screen's ScreenState.Problem.
 * @param failedTries failed tries in a row (rememberFailedTries or the view model counts them);
 *   Report a bug appears from the third.
 * @param onTryAgain loads the part again; shown only when another try can help.
 * @param modifier where the state sits, in place of the part that failed.
 * @param wholePage true when the whole page failed (big icon, page heading); false for one part
 *   of a page, such as a shelf, which gets a smaller heading and no icon.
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
    Column(
        modifier.padding(top = 24.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp),
        horizontalAlignment = Alignment.Start,
    ) {
        // Step 1: the big icon, for a whole page only; decoration, so screen readers skip it.
        if (wholePage) StateIcon()
        // Step 2: the heading, marked as one so TalkBack and VoiceOver can jump to it.
        val heading = if (wholePage) Res.string.common__screenState__headingPage else Res.string.common__screenState__headingPart
        Text(
            text = stringResource(heading),
            style = if (wholePage) MaterialTheme.typography.headlineSmall else MaterialTheme.typography.titleLarge,
            color = LocalGhemotocColors.current.heading,
            modifier = Modifier.semantics { heading() },
        )
        // Step 3: one line saying what happened and what to do.
        Text(
            text = problemText(problem),
            style = MaterialTheme.typography.bodyMedium,
            color = LocalGhemotocColors.current.body,
        )
        // Step 4: the actions that can help with this problem.
        StateActions(problem, failedTries, onTryAgain, onReportBug)
    }
}

/** Try again (main) and, after three failed tries, Report a bug (quiet), wrapping at large text. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun StateActions(problem: DataProblem, failedTries: Int, onTryAgain: () -> Unit, onReportBug: (() -> Unit)?) {
    val showsTryAgain = offersTryAgain(problem)
    val showsReportBug = onReportBug != null && offersReportBug(problem, failedTries)
    if (!showsTryAgain && !showsReportBug) return
    FlowRow(horizontalArrangement = Arrangement.spacedBy(12.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        if (showsTryAgain) {
            Button(onClick = onTryAgain, modifier = Modifier.heightIn(min = TouchTarget)) {
                Text(stringResource(Res.string.common__screenState__tryAgain))
            }
        }
        if (showsReportBug && onReportBug != null) {
            OutlinedButton(onClick = onReportBug, modifier = Modifier.heightIn(min = TouchTarget)) {
                Text(stringResource(Res.string.common__screenState__reportBug))
            }
        }
    }
}

/** The 72 dp lilac tile with the refresh line icon (the canvas's big state icon). */
@Composable
private fun StateIcon() {
    val colors = LocalGhemotocColors.current
    Box(
        Modifier.size(72.dp).background(colors.tint, RoundedCornerShape(20.dp)),
        contentAlignment = Alignment.Center,
    ) {
        Icon(GhemotocIcons.Refresh, contentDescription = null, tint = colors.heading, modifier = Modifier.size(36.dp))
    }
}

/** The line of words for [problem], in the reader's language. */
@Composable
private fun problemText(problem: DataProblem): String =
    when (problemLineFor(problem)) {
        ProblemLine.Offline -> stringResource(Res.string.common__screenState__problems__offline)
        ProblemLine.SignedOut -> stringResource(Res.string.common__screenState__problems__signedOut)
        ProblemLine.NotAllowed -> stringResource(Res.string.common__screenState__problems__notAllowed)
        ProblemLine.NotFound -> stringResource(Res.string.common__screenState__problems__notFound)
        ProblemLine.Refused -> stringResource(Res.string.common__screenState__problems__refused, GhemotocBrand.productName)
        ProblemLine.TooMany -> stringResource(Res.string.common__screenState__problems__tooMany)
        ProblemLine.ServerError -> stringResource(Res.string.common__screenState__problems__serverError, GhemotocBrand.productName)
    }
