/*
 * The width and margins every page shares (APPS-HUB-1; its own file since APPS-HUB-2).
 * Who calls it: Home, the story screens, and later every other page.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.Dp
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace

/**
 * A part of a page: inside the margins, clear of a camera at the side, never too wide.
 *
 * @param top the space above it, a name from GhemotocSpace.
 */
@Composable
fun PageSection(top: Dp = GhemotocSpace.large, content: @Composable () -> Unit) {
    Box(
        Modifier
            .fillMaxWidth()
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
            .padding(start = GhemotocSpace.pageMargin, end = GhemotocSpace.pageMargin, top = top),
        contentAlignment = Alignment.TopCenter,
    ) {
        Box(Modifier.widthIn(max = GhemotocSize.columnMax).fillMaxWidth()) { content() }
    }
}

/**
 * The margin at each side of a grid or a list that scrolls over the whole page while its content
 * stays in the page's column.
 *
 * @param page the page's width.
 */
@Composable
internal fun columnMargin(page: Dp): Dp = maxOf(GhemotocSpace.pageMargin, (page - GhemotocSize.columnMax) / 2)

/** Room to scroll the last line clear of the bars at the foot, the Continue bar too. */
@Composable
fun PageFoot() {
    Spacer(
        Modifier
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Bottom))
            .height(GhemotocSpace.section + LocalBarRoom.current),
    )
}
