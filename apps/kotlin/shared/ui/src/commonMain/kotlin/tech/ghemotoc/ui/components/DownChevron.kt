/*
 * The arrow head every drop-down has (S1-E16-17b; drawn twice before).
 * Who calls it: MenuChip and PickField.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.components

import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize

/** 14 dp, pointing down; decoration. */
@Composable
internal fun DownChevron(color: Color) =
    AppIcon(GhemotocIcons.ChevronDown, spokenName = null, size = GhemotocSize.iconArrow, tint = color)
