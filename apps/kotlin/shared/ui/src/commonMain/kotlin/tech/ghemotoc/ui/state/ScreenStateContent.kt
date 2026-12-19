/*
 * Draws one view for each ScreenState (APPS-ANDROID-8), so no screen can forget a state:
 * Loading shows the skeleton (X39), Problem shows Could not load (X40), Empty shows the screen's
 * own empty state and Ready shows the content.
 * Who calls it: every screen the area builders add in :shared:ui, with the state its view model
 * exposes (ScreenStateLoader.state, APPS-3).
 * What it calls next: LoadingPlaceholder, CouldNotLoad and the screen's own empty and ready views.
 *
 * Design every state (Catalan, 2026): an empty Library or a lost connection is a screen too.
 */
package tech.ghemotoc.ui.state

import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import tech.ghemotoc.data.ScreenState

/**
 * The view for [state].
 *
 * @param state the screen's state, collected from its view model.
 * @param pageName what is loading ("Home"), for the screen reader's "Loading Home".
 * @param onTryAgain loads again (the view model's load); Could not load calls it.
 * @param modifier where the content sits.
 * @param onReportBug opens Report a bug once three tries in a row have failed; null hides it.
 * @param loading the skeleton blocks in the shape of the page (SkeletonBlock).
 * @param empty the screen's empty state, with its next step.
 * @param ready the content.
 */
@Composable
fun <T> ScreenStateContent(
    state: ScreenState<T>,
    pageName: String,
    onTryAgain: () -> Unit,
    modifier: Modifier = Modifier,
    onReportBug: (() -> Unit)? = null,
    loading: @Composable ColumnScope.() -> Unit,
    empty: @Composable () -> Unit,
    ready: @Composable (T) -> Unit,
) {
    val failedTries = rememberFailedTries(state)
    when (state) {
        ScreenState.Loading -> LoadingPlaceholder(pageName = pageName, modifier = modifier, blocks = loading)
        is ScreenState.Problem -> CouldNotLoad(
            problem = state.problem,
            failedTries = failedTries,
            onTryAgain = onTryAgain,
            modifier = modifier,
            onReportBug = onReportBug,
        )
        ScreenState.Empty -> empty()
        is ScreenState.Ready -> ready(state.value)
    }
}

/**
 * Counts failed tries in a row for [state], through Try again's trip via Loading (Could not load
 * itself leaves the screen while the next try loads, so it can't count). A plain remember: turning
 * the phone starts the count again rather than counting the same failure twice.
 */
@Composable
fun rememberFailedTries(state: ScreenState<*>): Int {
    var failedTries by remember { mutableIntStateOf(0) }
    // Each new state is counted once; Problem, Loading, Problem are three different states.
    LaunchedEffect(state) { failedTries = nextFailedTries(failedTries, state) }
    return failedTries
}
