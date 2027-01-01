/*
 * Icons on Android: Phosphor's drawings, which the website has too (S1-E16-63, S1-E16-64).
 * Who calls it: components/AppIcon.kt.
 * What it calls next: GhemotocIcons.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.painter.Painter
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.rememberVectorPainter
import androidx.compose.ui.unit.Dp
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize

/** The drawing itself; it is sharp at every size. Under 20 wide it is the bold one, where there is one. */
@Composable
actual fun iconPicture(icon: ImageVector, size: Dp): Painter =
    rememberVectorPainter(if (size < GhemotocSize.icon) boldOf(icon) else icon)

/** Phosphor draws a thicker icon as a picture of its own (Sasha's icon rules, 1 January 2027). */
private fun boldOf(icon: ImageVector): ImageVector = when (icon) {
    GhemotocIcons.ChevronDown -> GhemotocIcons.ChevronDownBold
    GhemotocIcons.Settings -> GhemotocIcons.SettingsBold
    GhemotocIcons.LogOut -> GhemotocIcons.LogOutBold
    else -> icon
}
