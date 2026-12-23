/*
 * The buttons of a writer's page: Follow, Unblock, Share and the three dots (APPS-HUB-6; board C04).
 * Who calls it: WriterPage and the page's top bar.
 * What it calls next: WriterActions.
 */
package tech.ghemotoc.ui.writer

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.DropdownMenu
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.BarButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.MenuLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStory__moreOptions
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
        QuietButton(
            stringResource(Res.string.people__follow__following),
            onClick = { onFollow(false) },
            modifier = Modifier.fillMaxWidth(),
            icon = GhemotocIcons.Check,
            isSelected = true,
            spokenText = stringResource(Res.string.people__follow__followingNamed, name),
        )
    } else {
        MainButton(
            stringResource(Res.string.people__follow__follow),
            onClick = { onFollow(true) },
            modifier = Modifier.fillMaxWidth(),
            spokenText = stringResource(Res.string.people__follow__followNamed, name),
        )
    }
}

/** Ends the block. */
@Composable
internal fun UnblockButton(name: String, onUnblock: () -> Unit) =
    QuietButton(stringResource(Res.string.people__safety__unblock, name), onClick = onUnblock, modifier = Modifier.fillMaxWidth())

/** Share and the three dots. Nobody can report or block themselves, so the own page has no menu. */
@Composable
internal fun WriterMenuButtons(content: WriterContent, actions: WriterActions) {
    BarButton(GhemotocIcons.Share, stringResource(Res.string.sharing__button__button), onClick = actions.share)
    if (content.profile.isMe) return
    var isOpen by remember { mutableStateOf(false) }
    val close = { isOpen = false }
    Box {
        BarButton(GhemotocIcons.More, stringResource(Res.string.appStory__moreOptions), onClick = { isOpen = true })
        DropdownMenu(expanded = isOpen, onDismissRequest = close, containerColor = GhemotocTokens.colors.paper) {
            MenuLine(stringResource(Res.string.reading__storyPage__reportShort), GhemotocIcons.Flag, close, onPick = actions.report)
            // Someone already blocked has Unblock on the page itself.
            if (content.isMember && !content.profile.iBlocked) {
                val words = "${stringResource(Res.string.people__safety__blockShort)} @${content.profile.handle}"
                MenuLine(words, GhemotocIcons.Block, close, onPick = actions.block)
            }
        }
    }
}
