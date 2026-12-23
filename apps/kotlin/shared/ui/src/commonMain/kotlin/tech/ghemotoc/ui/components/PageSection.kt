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
import androidx.compose.ui.unit.dp

/** The page's side margin on a phone. */
val PageEdge = 16.dp

/** Lines stay readable on a phone held sideways and a small tablet. */
private val WidestContent = 720.dp

/**
 * A part of a page: inside the margins, clear of a camera at the side, never too wide.
 *
 * @param top the space above it, in dp.
 */
@Composable
fun PageSection(top: Int = 16, content: @Composable () -> Unit) {
    Box(
        Modifier
            .fillMaxWidth()
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
            .padding(start = PageEdge, end = PageEdge, top = top.dp),
        contentAlignment = Alignment.TopCenter,
    ) {
        Box(Modifier.widthIn(max = WidestContent).fillMaxWidth()) { content() }
    }
}

/** Room to scroll the last line clear of the bars at the foot. */
@Composable
fun PageFoot() {
    Spacer(
        Modifier
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Bottom))
            .height(24.dp),
    )
}
