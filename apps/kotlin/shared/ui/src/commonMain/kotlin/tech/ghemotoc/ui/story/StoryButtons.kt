/*
 * The story page's buttons: read, the library shelf, Share and the three dots (APPS-HUB-2; board
 * B01).
 * Who calls it: StoryPage and the story page's top bar.
 * What it calls next: StoryActions.
 */
package tech.ghemotoc.ui.story

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedIconButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.LibraryShelf
import tech.ghemotoc.ui.components.BarButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStory__moreOptions
import tech.ghemotoc.ui.resources.appStory__onShelf
import tech.ghemotoc.ui.resources.appStory__removeFromLibrary
import tech.ghemotoc.ui.resources.sharing__button__button
import tech.ghemotoc.ui.resources.library__button__addToLibrary
import tech.ghemotoc.ui.resources.people__follow__followStory
import tech.ghemotoc.ui.resources.people__follow__followingStory
import tech.ghemotoc.ui.resources.reading__storyPage__blockWriter
import tech.ghemotoc.ui.resources.reading__storyPage__reportShort
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The main button and, for a member, the shelf button beside it. */
@Composable
internal fun StoryButtons(content: StoryPageContent, actions: StoryActions) {
    val step = readingStep(content.story, content.library)
    Row(horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically) {
        if (step != null) {
            MainButton(
                readingStepText(step, content.story.isPoetry),
                onClick = { actions.openChapter(step.opens) },
                Modifier.weight(1f),
            )
        }
        if (content.isMember && content.story.isPublic) ShelfButton(content.library?.shelf, actions.pickShelf)
    }
}

/** The chapter a step opens. */
internal val ReadingStep.opens: String
    get() = when (this) {
        is ReadingStep.Start -> chapterCode
        is ReadingStep.ReadAgain -> chapterCode
        is ReadingStep.Continue -> target.chapterCode
    }

/** A plus, or a tick once the story is on a shelf; it opens the list of shelves. */
@Composable
private fun ShelfButton(shelf: LibraryShelf?, onPick: (LibraryShelf?) -> Unit) {
    var isOpen by remember { mutableStateOf(false) }
    val spokenName = if (shelf == null) {
        stringResource(Res.string.library__button__addToLibrary)
    } else {
        stringResource(Res.string.appStory__onShelf, stringResource(shelfName(shelf)))
    }
    Box {
        OutlinedIconButton(
            onClick = { isOpen = true },
            modifier = Modifier.size(48.dp),
            shape = RoundedCornerShape(GhemotocRadii.field),
            border = BorderStroke(1.dp, GhemotocTokens.colors.controlBorder),
        ) {
            Icon(
                if (shelf == null) GhemotocIcons.Plus else GhemotocIcons.Check,
                contentDescription = spokenName,
                modifier = Modifier.size(24.dp),
                tint = GhemotocTokens.colors.heading,
            )
        }
        ShelfMenu(isOpen, shelf, onClose = { isOpen = false }, onPick)
    }
}

/** The three shelves, the story's own ticked, and a way off them. */
@Composable
private fun ShelfMenu(isOpen: Boolean, shelf: LibraryShelf?, onClose: () -> Unit, onPick: (LibraryShelf?) -> Unit) {
    DropdownMenu(expanded = isOpen, onDismissRequest = onClose, containerColor = GhemotocTokens.colors.paper) {
        LibraryShelf.entries.forEach { choice ->
            val isCurrent = choice == shelf
            DropdownMenuItem(
                text = { Text(stringResource(shelfName(choice)), style = MaterialTheme.typography.bodyMedium) },
                onClick = {
                    onClose()
                    if (!isCurrent) onPick(choice)
                },
                modifier = Modifier.semantics { selected = isCurrent },
                trailingIcon = { if (isCurrent) MenuIcon(GhemotocIcons.Check) },
            )
        }
        if (shelf != null) {
            MenuLine(stringResource(Res.string.appStory__removeFromLibrary), GhemotocIcons.Minus, onClose) { onPick(null) }
        }
    }
}

/** Share and the three dots. A story only its writer can see has no link to share. */
@Composable
internal fun StoryMenuButtons(content: StoryPageContent, actions: StoryActions) {
    if (content.story.isPublic) {
        BarButton(GhemotocIcons.Share, stringResource(Res.string.sharing__button__button), onClick = actions.share)
    }
    // The writer can't report, block or follow themselves, so their own page has no menu.
    if (!content.story.isOwner) MoreButton(content, actions)
}

/** Follow, Report and Block. */
@Composable
private fun MoreButton(content: StoryPageContent, actions: StoryActions) {
    var isOpen by remember { mutableStateOf(false) }
    val close = { isOpen = false }
    Box {
        BarButton(GhemotocIcons.More, stringResource(Res.string.appStory__moreOptions), onClick = { isOpen = true })
        DropdownMenu(expanded = isOpen, onDismissRequest = close, containerColor = GhemotocTokens.colors.paper) {
            if (canFollowStory(content)) {
                val isFollowing = content.follow?.following == true
                val words = if (isFollowing) Res.string.people__follow__followingStory else Res.string.people__follow__followStory
                val icon = if (isFollowing) GhemotocIcons.Check else GhemotocIcons.Bell
                MenuLine(stringResource(words), icon, close, Modifier.semantics { selected = isFollowing }) {
                    actions.follow(!isFollowing)
                }
            }
            MenuLine(stringResource(Res.string.reading__storyPage__reportShort), GhemotocIcons.Flag, close, onPick = actions.report)
            if (canBlockWriter(content)) {
                val words = "${stringResource(Res.string.reading__storyPage__blockWriter)} @${content.story.writer.handle}"
                MenuLine(words, GhemotocIcons.Block, close, onPick = actions.block)
            }
        }
    }
}

/** One line of a menu; picking it closes the menu first. */
@Composable
private fun MenuLine(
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
private fun MenuIcon(icon: ImageVector) {
    Icon(icon, contentDescription = null, modifier = Modifier.size(20.dp), tint = GhemotocTokens.colors.heading)
}
