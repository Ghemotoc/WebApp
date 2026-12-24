/*
 * A row with a name, a value and an arrow (S1-E16-17a; it replaces the rows in a box).
 * Who calls it: Settings, the lists in Library, and the ways to a longer list on other pages.
 * What it calls next: ListRow, and whatever the screen passes as onOpen.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.size
import androidx.compose.material3.Icon
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The row; all of it is one button.
 *
 * @param value what is set or how many there are, or null for a name alone.
 * @param icon decoration in front of [name], or null for none.
 * @param hasArrow false for a row that does something here instead of opening a page.
 * @param color of the icon and the name; the warning color for a deletion.
 */
@Composable
internal fun SettingRow(
    name: String,
    onOpen: () -> Unit,
    modifier: Modifier = Modifier,
    value: String? = null,
    icon: ImageVector? = null,
    hasArrow: Boolean = true,
    color: Color = GhemotocTokens.colors.heading,
) {
    val hasRoomForArrow = !hasLargeText()
    ListRow(
        name,
        line = null,
        look = RowLook(GhemotocText.body, color, GhemotocText.meta),
        onOpen = onOpen,
        modifier = modifier,
        end = value?.let { RowEnd(it) },
        before = { if (icon != null) Icon(icon, contentDescription = null, Modifier.size(GhemotocSize.icon), tint = color) },
        after = { if (hasArrow && hasRoomForArrow) ForwardArrow() },
    )
}
