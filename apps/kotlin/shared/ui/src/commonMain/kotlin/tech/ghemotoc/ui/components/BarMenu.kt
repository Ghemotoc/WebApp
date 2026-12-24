/*
 * The three dots with their menu, in a bar or beside something people wrote (S1-E16-23; its own file
 * since S1-E16-24).
 * Who calls it: the Inbox, a chat, a request, and the forums and spaces.
 * What it calls next: Material 3's drop-down menu, with the MenuLines the screen passes.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.Box
import androidx.compose.material3.DropdownMenu
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStory__moreOptions
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The three dots and their menu.
 *
 * @param spokenName what a screen reader says, where a page has more than one of them.
 * @param lines gets what closes the menu.
 */
@Composable
internal fun BarMenu(spokenName: String = stringResource(Res.string.appStory__moreOptions), lines: @Composable (close: () -> Unit) -> Unit) {
    var isOpen by remember { mutableStateOf(false) }
    val close = { isOpen = false }
    Box {
        MoreOptionsButton(spokenName) { isOpen = true }
        DropdownMenu(expanded = isOpen, onDismissRequest = close, containerColor = GhemotocTokens.colors.paper) { lines(close) }
    }
}
