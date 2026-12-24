/*
 * One line of a drop-down menu: words, and a tick on the choice in use (APPS-HUB-2; without icons
 * since S1-E16-18c).
 * Who calls it: the menus of the story page, the reader and a writer's page, and every list of
 * choices.
 * What it calls next: Material 3's DropdownMenuItem.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.size
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * One line of a menu; picking it closes the menu first.
 *
 * @param isPicked true or false for a choice or a switch, which has a tick when it is on; null for
 *   a line that only does something.
 */
@Composable
fun MenuLine(words: String, onClose: () -> Unit, isPicked: Boolean? = null, onPick: () -> Unit) {
    DropdownMenuItem(
        text = { Text(words, style = GhemotocText.body) },
        onClick = {
            onClose()
            onPick()
        },
        modifier = if (isPicked == null) Modifier else Modifier.semantics { selected = isPicked },
        trailingIcon = if (isPicked == true) ({ MenuIcon(GhemotocIcons.Check) }) else null,
    )
}

/** A menu's icon; the words beside it say what it means. */
@Composable
private fun MenuIcon(icon: ImageVector) {
    Icon(icon, contentDescription = null, modifier = Modifier.size(GhemotocSize.icon), tint = GhemotocTokens.colors.heading)
}
