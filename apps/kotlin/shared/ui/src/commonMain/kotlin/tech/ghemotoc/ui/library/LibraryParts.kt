/*
 * Pieces the Library's pages share (APPS-LIB-1; boards C01, C02, X17 and X20).
 * Who calls it: every screen in ui/library.
 * What it calls next: the shared Loading and Could not load states, and the ways to join.
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.LifecycleResumeEffect
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.EmptyPage
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.StatusBarStrip
import tech.ghemotoc.ui.components.WithPageColor
import tech.ghemotoc.ui.components.pageColor
import tech.ghemotoc.ui.navigation.LocalDrawsBackButton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appEmptyPages__headline__libraryVisitor
import tech.ghemotoc.ui.resources.appLibrary__visitorBody
import tech.ghemotoc.ui.signin.JoinFree
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Reads the page again each time it comes back into view. */
@Composable
internal fun RefreshOnReturn(loader: LibraryPageLoader<*>) {
    LifecycleResumeEffect(loader) {
        loader.refreshQuietly()
        onPauseOrDispose { }
    }
}

/**
 * A pushed page: the bar with Back (where the phone's frame doesn't draw it), the title and the
 * page's buttons, then the page, clear of the camera, the bars and the keyboard, never too wide.
 * The bar stays while the page scrolls, so Save and Done are always in reach.
 *
 * @param title the page's name in the bar, or null while it isn't known yet.
 * @param hasBack false for a page that replaces every other, such as a closing account's.
 * @param hasMargins false for an EmptyPage, which has its own.
 * @param buttons what stands at the end of the bar.
 */
@Composable
internal fun PushedPage(
    modifier: Modifier,
    title: String?,
    hasBack: Boolean = true,
    hasMargins: Boolean = true,
    buttons: @Composable RowScope.() -> Unit = {},
    content: @Composable BoxScope.() -> Unit,
) {
    val belowTheBar = WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal + WindowInsetsSides.Bottom)
    WithPageColor {
        Column(modifier.fillMaxSize().background(pageColor())) {
            StatusBarStrip()
            // On iPhone Apple's own bar has Back, so an empty bar here would only take room.
            if (hasBack && (title != null || LocalDrawsBackButton.current)) ScreenTopBar(title, buttons = buttons)
            Box(
                Modifier.weight(1f).fillMaxWidth().windowInsetsPadding(belowTheBar),
                contentAlignment = Alignment.TopCenter,
            ) {
                val column = Modifier.padding(horizontal = GhemotocSpace.pageMargin).widthIn(max = GhemotocSize.columnMax)
                Box((if (hasMargins) column else Modifier).fillMaxSize()) { content() }
            }
        }
    }
}

/**
 * Loading, signed out, could not load, or the page.
 *
 * @param pageName for a screen reader's "Loading Reading".
 * @param loading grey blocks in the shape of the page.
 * @param signedOut the ways in; a shelf shows LibrarySignedOut instead.
 */
@Composable
internal fun <T> LibraryPage(
    state: ScreenState<T>,
    pageName: String,
    onTryAgain: () -> Unit,
    loading: @Composable ColumnScope.() -> Unit,
    signedOut: @Composable () -> Unit = { JoinOrLogIn() },
    ready: @Composable (T) -> Unit,
) {
    val failedTries = rememberFailedTries(state)
    when (state) {
        ScreenState.Loading -> LoadingPlaceholder(pageName, Modifier.padding(top = GhemotocSpace.section), blocks = loading)
        is ScreenState.Problem ->
            if (state.problem == DataProblem.SignedOut) {
                Box(Modifier.padding(top = GhemotocSpace.section)) { signedOut() }
            } else {
                CouldNotLoad(state.problem, failedTries, onTryAgain)
            }
        // Each page says itself what an empty list means, so the loader never sends Empty.
        ScreenState.Empty -> Unit
        is ScreenState.Ready -> ready(state.value)
    }
}

/** What a library is for, and the way in; a whole page. */
@Composable
internal fun LibrarySignedOut() {
    EmptyPage(
        stringResource(Res.string.appEmptyPages__headline__libraryVisitor),
        stringResource(Res.string.appLibrary__visitorBody),
    ) { JoinFree() }
}

/** A quiet line of facts. */
@Composable
internal fun MetaText(text: String, modifier: Modifier = Modifier) {
    FactsText(text, modifier, style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
}
