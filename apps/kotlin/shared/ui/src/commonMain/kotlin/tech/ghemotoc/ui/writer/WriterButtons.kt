/*
 * The buttons of a writer's page: Follow, Unblock, Share and the three dots (APPS-HUB-6; board C04).
 * Who calls it: WriterPage and the page's top bar.
 * What it calls next: WriterActions.
 */
package tech.ghemotoc.ui.writer

import androidx.compose.foundation.layout.Box
import androidx.compose.material3.DropdownMenu
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.MenuLine
import tech.ghemotoc.ui.components.MoreOptionsButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appInbox__message
import tech.ghemotoc.ui.resources.people__follow__follow
import tech.ghemotoc.ui.resources.people__follow__followNamed
import tech.ghemotoc.ui.resources.people__follow__following
import tech.ghemotoc.ui.resources.people__follow__followingNamed
import tech.ghemotoc.ui.resources.people__safety__blockShort
import tech.ghemotoc.ui.resources.people__safety__unblock
import tech.ghemotoc.ui.resources.reading__storyPage__reportShort
import tech.ghemotoc.ui.resources.sharing__button__button
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Follow, or a quiet Following with a tick; a tap on that stops following. */
@Composable
internal fun FollowButton(isFollowing: Boolean, name: String, onFollow: (Boolean) -> Unit) {
    if (isFollowing) {
        ButtonGroup {
            QuietButton(
                stringResource(Res.string.people__follow__following),
                onClick = { onFollow(false) },
                icon = GhemotocIcons.Check,
                isSelected = true,
                spokenText = stringResource(Res.string.people__follow__followingNamed, name),
            )
        }
    } else {
        ButtonGroup {
            MainButton(
                stringResource(Res.string.people__follow__follow),
                onClick = { onFollow(true) },
                spokenText = stringResource(Res.string.people__follow__followNamed, name),
            )
        }
    }
}

/** Ends the block. */
@Composable
internal fun UnblockButton(name: String, onUnblock: () -> Unit) =
    ButtonGroup { QuietButton(stringResource(Res.string.people__safety__unblock, name), onClick = onUnblock) }

/** Share and the three dots. Nobody can report or block themselves, so the own page has no menu. */
@Composable
internal fun WriterMenuButtons(content: WriterContent, actions: WriterActions) {
    IconButton(GhemotocIcons.Share, stringResource(Res.string.sharing__button__button), onClick = actions.share)
    if (content.profile.isMe) return
    var isOpen by remember { mutableStateOf(false) }
    val close = { isOpen = false }
    Box {
        MoreOptionsButton { isOpen = true }
        DropdownMenu(expanded = isOpen, onDismissRequest = close, containerColor = GhemotocTokens.colors.paper) {
            if (content.profile.canMessage == true) {
                MenuLine(stringResource(Res.string.appInbox__message), close, onPick = actions.message)
            }
            MenuLine(stringResource(Res.string.reading__storyPage__reportShort), close, onPick = actions.report)
            // Someone already blocked has Unblock on the page itself.
            if (content.isMember && !content.profile.iBlocked) {
                val words = "${stringResource(Res.string.people__safety__blockShort)} @${content.profile.handle}"
                MenuLine(words, close, onPick = actions.block)
            }
        }
    }
}
