/*
 * The top of a tab's first page (APPS-HUB-1): the bar with its name in the middle
 * (S1-E16-19; on a tablet too since S1-E16-18g).
 * Who calls it: HomeScreen, and later the other tabs' first pages.
 * What it calls next: CenteredBar; InAppleBar while an iPad's tabs stand at the top.
 *
 * Both stay put while the page scrolls under them (ListPage, S1-E16-18a), so nothing scrolls under
 * the clock or the camera. Android's frame already keeps the page below the status bar, so there the
 * strip has no height; the iPhone's first pages reach the top edge.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import tech.ghemotoc.ui.navigation.LocalAppleBar
import tech.ghemotoc.ui.navigation.LocalSideMenu
import tech.ghemotoc.ui.navigation.SideMenu
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** A strip in the bar's colour behind the status bar, as tall as the frame has left free. @param background the bar's colour. */
@Composable
fun StatusBarStrip(background: Color = GhemotocTokens.colors.paper) {
    Box(
        Modifier
            .fillMaxWidth()
            .background(background)
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Top)),
    )
}

/**
 * The page's title in the quiet bar; screen readers can jump to it.
 *
 * @param title the page's name.
 * @param action a button beside the title, such as Library's New shelf.
 * @param buttons icon buttons at the end of the bar; null for none.
 */
@Composable
fun PageTitle(
    title: String,
    action: (@Composable () -> Unit)? = null,
    buttons: (@Composable RowScope.() -> Unit)? = null,
) {
    // Apple's tabs at the top of an iPad already say which page this is, and its buttons stand on the
    // line of those tabs (S1-E16-68).
    LocalAppleBar.current?.let { bar ->
        return InAppleBar(bar, title = null) {
            buttons?.invoke(this)
            action?.invoke()
        }
    }
    // The same beside a page that Apple's bar belongs to: an empty bar would only push the page down.
    val saysName = LocalSideMenu.current != SideMenu.TabsOnTop
    if (!saysName && action == null && buttons == null) return
    val band = Modifier
        .fillMaxWidth()
        .plainBar()
        .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
    CenteredBar(
        band,
        end = {
            buttons?.invoke(this)
            action?.invoke()
        },
    ) {
        if (saysName) BarName(title)
    }
}

/** The name in the bar: one line, in the middle. */
@Composable
private fun BarName(title: String) {
    Text(
        text = title,
        modifier = Modifier.semantics { heading() },
        style = GhemotocText.titleBar,
        color = GhemotocTokens.colors.heading,
        maxLines = 1,
        overflow = TextOverflow.Ellipsis,
    )
}
