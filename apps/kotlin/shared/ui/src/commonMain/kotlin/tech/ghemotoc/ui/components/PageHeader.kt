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
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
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
 * The page's title on the lilac band; screen readers can jump to it.
 *
 * @param action a button at the end of the band, such as Library's New shelf.
 */
@Composable
fun PageTitle(title: String, action: (@Composable () -> Unit)? = null) {
    Row(
        Modifier
            .fillMaxWidth()
            .background(GhemotocTokens.colors.navGlass)
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
            .padding(end = if (action == null) 16.dp else 8.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(
            text = title,
            modifier = Modifier
                .weight(1f)
                .padding(start = 16.dp, top = 16.dp, bottom = 12.dp)
                .semantics { heading() },
            style = MaterialTheme.typography.headlineMedium,
            color = GhemotocTokens.colors.heading,
        )
        action?.invoke()
    }
}

/** A section's heading; screen readers can jump to it. */
@Composable
fun SectionHeading(title: String, modifier: Modifier = Modifier) {
    Text(
        text = title,
        modifier = modifier.fillMaxWidth().semantics { heading() },
        style = MaterialTheme.typography.titleLarge,
        color = GhemotocTokens.colors.heading,
    )
}
