/*
 * The room that a bar floating over the foot of a page takes, so that the page's last row and its
 * messages stand clear of it (S1-E16-48).
 * Who provides it: WithContinueBar, around the first page of Library, Write and Profile.
 * Who calls it: PageFoot, StartPage and Notice; InWindow takes it away again.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.components

import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.ui.unit.Dp
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.WithTextLimit

/** The height of the bar over this page with the gap under it; nothing (Compose's zero) on most pages. */
internal val LocalBarRoom = compositionLocalOf { Dp.Hairline }

/**
 * What a window over the page holds. It lies over the page's bar, so it leaves no room for it, and
 * keeps the quiet color and places its own buttons. On some phones it is outside the page's theme, so the limit on large text is set again.
 */
@Composable
internal fun InWindow(content: @Composable () -> Unit) {
    CompositionLocalProvider(
        LocalBarRoom provides GhemotocSpace.none,
        LocalPageColor provides null,
        LocalButtonPlace provides ButtonPlace.Anywhere,
    ) { WithOwnBar { WithTextLimit(content = content) } }
}
