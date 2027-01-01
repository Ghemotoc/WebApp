/*
 * The arrow head that says a line opens something (APPS-HUB-1; its own file since S1-E16-17a; each
 * system's own drawing since S1-E16-63).
 * Who calls it: SettingRow, SectionTitle and ListRow.
 * What it calls next: AppIcon.
 */
package tech.ghemotoc.ui.components

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.unit.LayoutDirection
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocTokens

/** How far the arrow moves to the end of its square, as a part of the square. */
private const val TOWARDS_THE_END = 0.15f

/**
 * The arrow, pointing the way reading goes; decoration, so screen readers skip it.
 *
 * @param ink its color: quiet, unless it should be seen first.
 */
@Composable
internal fun ForwardArrow(ink: Color = GhemotocTokens.colors.meta) {
    // The drawing stands in the middle of its square. It moves to the end, so that it ends near the page
    // margin, and it is turned round in a right-to-left language.
    val way = if (LocalLayoutDirection.current == LayoutDirection.Rtl) -1f else 1f
    val atTheEnd = Modifier.graphicsLayer {
        scaleX = way
        translationX = way * TOWARDS_THE_END * size.width
    }
    AppIcon(GhemotocIcons.ChevronRight, spokenName = null, atTheEnd, tint = ink)
}
