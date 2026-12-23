/*
 * Pieces the Library's pages share (APPS-LIB-1; boards C01, C02, X17 and X20).
 * Who calls it: every screen in ui/library.
 * What it calls next: the shared Loading and Could not load states, and the ways to join.
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.Role
import androidx.lifecycle.compose.LifecycleResumeEffect
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.StatusBarStrip
import tech.ghemotoc.ui.navigation.LocalDrawsBackButton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.library__signedOut__body
import tech.ghemotoc.ui.resources.library__signedOut__title
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.signin.PageHeading
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.theme.GhemotocRadii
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
 * @param buttons what stands at the end of the bar.
 */
@Composable
internal fun PushedPage(
    modifier: Modifier,
    title: String?,
    hasBack: Boolean = true,
    buttons: @Composable RowScope.() -> Unit = {},
    content: @Composable BoxScope.() -> Unit,
) {
    val belowTheBar = WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal + WindowInsetsSides.Bottom)
    Column(modifier.fillMaxSize().background(GhemotocTokens.colors.paper)) {
        StatusBarStrip()
        // On iPhone Apple's own bar has Back, so an empty bar here would only take room.
        if (hasBack && (title != null || LocalDrawsBackButton.current)) ScreenTopBar(title, buttons = buttons)
        Box(
            Modifier.weight(1f).fillMaxWidth().windowInsetsPadding(belowTheBar),
            contentAlignment = Alignment.TopCenter,
        ) {
            Box(Modifier.widthIn(max = GhemotocSize.columnMax).fillMaxSize().padding(horizontal = GhemotocSpace.pageMargin)) { content() }
        }
    }
}

/**
 * Loading, signed out, could not load, or the page.
 *
 * @param pageName for a screen reader's "Loading Reading".
 * @param loading grey blocks in the shape of the page.
 * @param signedOut the ways in; a page outside the Library leaves out what a library is for.
 */
@Composable
internal fun <T> LibraryPage(
    state: ScreenState<T>,
    pageName: String,
    onTryAgain: () -> Unit,
    loading: @Composable ColumnScope.() -> Unit,
    signedOut: @Composable () -> Unit = { LibrarySignedOut() },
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

/** What a library is for, and the ways in. */
@Composable
internal fun LibrarySignedOut() {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
        PageHeading(stringResource(Res.string.library__signedOut__title))
        PageText(stringResource(Res.string.library__signedOut__body))
        JoinOrLogIn()
    }
}

/** A box of rows with the box's own colour and corners. */
@Composable
internal fun RowsBox(content: @Composable ColumnScope.() -> Unit) {
    val shape = RoundedCornerShape(GhemotocRadii.card)
    Column(Modifier.fillMaxWidth().background(GhemotocTokens.colors.surfaceBox, shape), content = content)
}

/** A fine line between two rows of a box. */
@Composable
internal fun RowLine() {
    HorizontalDivider(Modifier.padding(horizontal = GhemotocSpace.pageMargin), color = GhemotocTokens.colors.lineBox)
}

/**
 * One row of a box; the whole row is the button.
 *
 * @param icon decoration beside [text].
 * @param color of the icon and the words; the warning colour for a deletion.
 * @param end what stands at the row's end, such as a number and an arrow.
 */
@Composable
internal fun BoxRow(
    icon: ImageVector,
    text: String,
    onClick: () -> Unit,
    color: Color = GhemotocTokens.colors.heading,
    end: @Composable RowScope.() -> Unit = {},
) {
    Row(
        Modifier
            .fillMaxWidth()
            .clickable(role = Role.Button, onClick = onClick)
            .heightIn(min = GhemotocSize.rowShort)
            .padding(horizontal = GhemotocSpace.pageMargin, vertical = GhemotocSpace.medium),
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Icon(icon, contentDescription = null, Modifier.size(GhemotocSize.icon), tint = color)
        Text(text, Modifier.weight(1f), style = GhemotocText.label, color = color)
        end()
    }
}

/** A quiet line of facts. */
@Composable
internal fun MetaText(text: String, modifier: Modifier = Modifier) {
    Text(text, modifier, style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
}
