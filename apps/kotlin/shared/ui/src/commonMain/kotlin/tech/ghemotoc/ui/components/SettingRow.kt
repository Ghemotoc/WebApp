/*
 * A row with a name, a value and an arrow (S1-E16-17a; it replaces the rows in a box).
 * Who calls it: Settings, the lists in Library, and the ways to a longer list on other pages.
 * What it calls next: ListRow, and whatever the screen passes as onOpen.
 */
package tech.ghemotoc.ui.components

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.unit.Dp
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** A value with more letters than this would leave no room for the name beside it. */
internal const val LONGEST_VALUE = 24

/**
 * A tile in front of a row's words, such as a forum's icon.
 *
 * @property lineStart where the line under the row starts, so that it begins under the words.
 */
internal class LeadingTile(val lineStart: Dp, val content: @Composable () -> Unit)

/**
 * The row; all of it is one button.
 *
 * @param onOpen what a tap does, or null for a row that only tells something.
 * @param value what is set or how many there are, or null for a name alone. A long one, such as an
 *   email address, stands under the name.
 * @param line a small line under the name.
 * @param icon decoration in front of [name], or null for none.
 * @param hasArrow false for a row that does something here instead of opening a page.
 * @param keepsArrow true to keep the arrow with the largest text, for a row that leaves the app.
 * @param color of the icon and the name; the warning color for a deletion.
 * @param tile a picture tile in front of the name, such as a forum's icon; the line under the row
 *   then starts under the words.
 */
@Composable
internal fun SettingRow(
    name: String,
    onOpen: (() -> Unit)?,
    modifier: Modifier = Modifier,
    value: String? = null,
    line: String? = null,
    icon: ImageVector? = null,
    hasArrow: Boolean = true,
    keepsArrow: Boolean = false,
    color: Color = GhemotocTokens.colors.heading,
    tile: LeadingTile? = null,
) {
    val hasRoomForArrow = keepsArrow || !hasLargeText()
    val isLong = value != null && value.length > LONGEST_VALUE
    ListRow(
        name,
        line = if (isLong) value else line,
        look = RowLook(GhemotocText.body, color, GhemotocText.meta),
        onOpen = onOpen,
        modifier = modifier,
        end = value?.takeUnless { isLong }?.let { RowEnd(it) },
        before = {
            if (icon != null) AppIcon(icon, spokenName = null, tint = color)
            tile?.content?.invoke()
        },
        lineStart = tile?.lineStart ?: GhemotocSpace.none,
        after = { if (hasArrow && onOpen != null && hasRoomForArrow) ForwardArrow() },
    )
}
