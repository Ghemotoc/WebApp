/*
 * The top of a tab's first page (APPS-HUB-1; the canvas's .lt title on the lilac bar).
 * Who calls it: HomeScreen, and later the other tabs' first pages.
 * What it calls next: nothing.
 *
 * StatusBarStrip stays put, so nothing scrolls under the clock or the camera; PageTitle scrolls
 * away with the page. Android's frame already keeps the page below the status bar, so there the
 * strip has no height; the iPhone's first pages reach the top edge.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Dp
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** A strip in the bar's colour behind the status bar, as tall as the frame has left free. */
@Composable
fun StatusBarStrip() {
    Box(
        Modifier
            .fillMaxWidth()
            .background(GhemotocTokens.colors.navGlass)
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Top)),
    )
}

/**
 * The page's title on the lilac band (white on a wide window); screen readers can jump to it.
 *
 * @param title the page's name.
 * @param action a button beside the title, such as Library's New shelf.
 * @param buttons icon buttons in a row above the title, or null for no row.
 */
@Composable
fun PageTitle(
    title: String,
    action: (@Composable () -> Unit)? = null,
    buttons: (@Composable RowScope.() -> Unit)? = null,
) {
    Column(
        Modifier
            .fillMaxWidth()
            .background(plainBarColour())
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal)),
    ) {
        if (buttons != null) {
            Row(
                Modifier.fillMaxWidth().heightIn(min = GhemotocSize.bar).padding(horizontal = GhemotocSpace.tiny),
                horizontalArrangement = Arrangement.End,
                verticalAlignment = Alignment.CenterVertically,
                content = buttons,
            )
        }
        Row(
            Modifier.fillMaxWidth().padding(end = if (action == null) GhemotocSpace.large else GhemotocSpace.small),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            TitleWords(title, Modifier.weight(1f), topGap = if (buttons == null) GhemotocSpace.large else GhemotocSpace.none)
            if (action != null) action()
        }
    }
}

/** The title itself, lined up with the page's own margin. */
@Composable
private fun TitleWords(title: String, modifier: Modifier, topGap: Dp) {
    Text(
        text = title,
        modifier = modifier
            .padding(start = GhemotocSpace.large, top = topGap, bottom = GhemotocSpace.medium)
            .semantics { heading() },
        style = GhemotocText.titlePage,
        color = GhemotocTokens.colors.heading,
    )
}

/** A section's heading; screen readers can jump to it. */
@Composable
fun SectionHeading(title: String, modifier: Modifier = Modifier) {
    Text(
        text = title,
        modifier = modifier.fillMaxWidth().semantics { heading() },
        style = GhemotocText.titleSection,
        color = GhemotocTokens.colors.heading,
    )
}
