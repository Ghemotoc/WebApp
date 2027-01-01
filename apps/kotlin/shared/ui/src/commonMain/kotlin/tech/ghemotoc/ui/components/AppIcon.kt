/*
 * One icon inside a shared page or the menu, drawn with the picture of the device's own set
 * (S1-E16-64).
 * Who calls it: every icon of the shared pages and the menus. Compose's own Icon() would draw our set on
 * an iPhone too, so scripts/contracts/app-apple-symbols.test.ts keeps it out of the pages.
 * What it calls next: iconPicture(), which each system answers itself.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.size
import androidx.compose.material3.Icon
import androidx.compose.material3.LocalContentColor
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.unit.Dp
import tech.ghemotoc.ui.platform.iconPicture
import tech.ghemotoc.ui.theme.GhemotocSize

/**
 * @param icon one of GhemotocIcons.
 * @param spokenName what the screen reader says, or null when words beside it say it.
 */
@Composable
fun AppIcon(
    icon: ImageVector,
    spokenName: String?,
    modifier: Modifier = Modifier,
    size: Dp = GhemotocSize.icon,
    tint: Color = LocalContentColor.current,
) = Icon(iconPicture(icon, size), spokenName, modifier.size(size), tint)
