/*
 * One line of a drop-down menu, with its icon (APPS-HUB-2; its own file since the reader has a menu
 * too, APPS-HUB-3).
 * Who calls it: the story page's menus and the reader's.
 * What it calls next: Material 3's DropdownMenuItem.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.size
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.unit.dp
import tech.ghemotoc.ui.theme.GhemotocTokens

/** One line of a menu; picking it closes the menu first. */
@Composable
fun MenuLine(
    words: String,
    icon: ImageVector,
    onClose: () -> Unit,
    modifier: Modifier = Modifier,
    onPick: () -> Unit,
) {
    DropdownMenuItem(
        text = { Text(words, style = MaterialTheme.typography.bodyMedium) },
        onClick = {
            onClose()
            onPick()
        },
        modifier = modifier,
        leadingIcon = { MenuIcon(icon) },
    )
}

/** A menu's icon; the words beside it say what it means. */
@Composable
fun MenuIcon(icon: ImageVector) {
    Icon(icon, contentDescription = null, modifier = Modifier.size(20.dp), tint = GhemotocTokens.colors.heading)
}
