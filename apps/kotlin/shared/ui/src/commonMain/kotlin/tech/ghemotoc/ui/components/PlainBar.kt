/*
 * What every quiet bar looks like: the page's own color, and on a phone one fine line that parts it
 * from the page (S1-E16-51; Robert, 1 Jan 2027: white bars).
 * Who calls it: ScreenTopBar, PageTitle, SearchBar and FullWindowPage; the phone's tabs have the same
 * line on their other side.
 * What it calls next: nothing.
 *
 * Beside a menu there is no line: the page is one white column there, and the menu has its own edge.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.background
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The page's color, with the line at its foot on a phone; an empty page has none. */
@Composable
internal fun Modifier.plainBar(): Modifier {
    val bar = background(pageColor())
    // An empty page and its bar are one surface (S1-E16-80).
    return if (hasSideMenu(windowSize()) || isOnEmptyPage()) bar else bar.lineAtFoot(GhemotocTokens.colors.border)
}

/** A fine line along the foot, inside the bar, so that the bar keeps its height. */
private fun Modifier.lineAtFoot(color: Color): Modifier = drawWithContent {
    drawContent()
    val thickness = GhemotocFixed.line.toPx()
    drawRect(color, Offset(0f, size.height - thickness), Size(size.width, thickness))
}
