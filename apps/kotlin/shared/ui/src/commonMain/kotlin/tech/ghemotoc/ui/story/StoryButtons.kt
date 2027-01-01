/*
 * The story page's buttons: read, the library shelf, Share and the three dots (APPS-HUB-2;
 * S1-E16-18c; S1-E16-32; boards B01, B01b and B29).
 * Who calls it: StoryPage and the story page's top bar.
 * What it calls next: StoryActions.
 */
package tech.ghemotoc.ui.story

import androidx.compose.foundation.layout.Box
import androidx.compose.material3.DropdownMenu
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.LibraryShelf
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.MenuLine
import tech.ghemotoc.ui.components.MoreOptionsButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStory__addToShelf
import tech.ghemotoc.ui.resources.appStory__onShelf
import tech.ghemotoc.ui.resources.appStory__removeFromLibrary
import tech.ghemotoc.ui.resources.appStory__reportStory
import tech.ghemotoc.ui.resources.classicDownload__button
import tech.ghemotoc.ui.resources.people__follow__followStory
import tech.ghemotoc.ui.resources.people__follow__followingStory
import tech.ghemotoc.ui.resources.reading__storyLikes__like
import tech.ghemotoc.ui.resources.reading__storyLikes__liked
import tech.ghemotoc.ui.resources.reading__storyPage__blockWriter
import tech.ghemotoc.ui.resources.recipes__book__startCooking
import tech.ghemotoc.ui.resources.sharing__button__button
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The main button, a member's shelf button beside it and Download for a classic that has a file. @param isBesideCover on a wide window's head. */
@Composable
internal fun StoryButtons(content: StoryPageContent, actions: StoryActions, isBesideCover: Boolean = false) {
    val step = readingStep(content.story, content.library)
    ButtonGroup(isBesideCover = isBesideCover, pairsFirst = true, fillsColumn = true) {
        if (step != null) {
            // A cookbook starts at its first recipe, not at an introduction before it.
            val firstRecipe = if (step is ReadingStep.Start) content.story.firstRecipe else null
            val words = if (firstRecipe == null) {
                readingStepText(step, content.story.isPoetry)
            } else {
                stringResource(Res.string.recipes__book__startCooking)
            }
            val open = if (step is ReadingStep.Continue) actions.continueChapter else actions.openChapter
            MainButton(words, onClick = { open(firstRecipe ?: step.opens) })
        }
        if (content.isMember && content.story.isPublic) ShelfButton(content.library?.shelf, actions.pickShelf)
        if (content.download != null) {
            QuietButton(stringResource(Res.string.classicDownload__button), actions.download, icon = GhemotocIcons.Download)
        }
    }
}

/** The chapter a step opens. */
internal val ReadingStep.opens: String
    get() = when (this) {
        is ReadingStep.Start -> chapterCode
        is ReadingStep.ReadAgain -> chapterCode
        is ReadingStep.Continue -> target.chapterCode
    }

/** "Add to shelf", or the shelf's name with a tick; it opens the list of shelves. */
@Composable
private fun ShelfButton(shelf: LibraryShelf?, onPick: (LibraryShelf?) -> Unit) {
    var isOpen by remember { mutableStateOf(false) }
    // The menu hangs from this box, so the group measures one thing and not two.
    Box(propagateMinConstraints = true) {
        if (shelf == null) {
            QuietButton(stringResource(Res.string.appStory__addToShelf), onClick = { isOpen = true })
        } else {
            val name = stringResource(shelfName(shelf))
            QuietButton(
                name,
                onClick = { isOpen = true },
                icon = GhemotocIcons.Check,
                spokenText = stringResource(Res.string.appStory__onShelf, name),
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
            MenuLine(stringResource(shelfName(choice)), onClose, isPicked = isCurrent) { if (!isCurrent) onPick(choice) }
        }
        if (shelf != null) MenuLine(stringResource(Res.string.appStory__removeFromLibrary), onClose) { onPick(null) }
    }
}

/** Share and the three dots. A story only its writer can see has no link to share. */
@Composable
internal fun StoryMenuButtons(content: StoryPageContent, actions: StoryActions) {
    if (content.story.isPublic) {
        IconButton(GhemotocIcons.Share, stringResource(Res.string.sharing__button__button), onClick = actions.share)
    }
    // The writer can't report, block or follow themselves, so their own page has no menu.
    if (!content.story.isOwner) MoreButton(content, actions)
}

/** Like, Follow, Report and Block. */
@Composable
private fun MoreButton(content: StoryPageContent, actions: StoryActions) {
    var isOpen by remember { mutableStateOf(false) }
    val close = { isOpen = false }
    Box {
        MoreOptionsButton { isOpen = true }
        DropdownMenu(expanded = isOpen, onDismissRequest = close, containerColor = GhemotocTokens.colors.paper) {
            content.like?.let { like ->
                val words = if (like.liked) Res.string.reading__storyLikes__liked else Res.string.reading__storyLikes__like
                MenuLine(stringResource(words), close, isPicked = like.liked) { actions.like(!like.liked) }
            }
            if (canFollowStory(content)) {
                val isFollowing = content.follow?.following == true
                val words = if (isFollowing) Res.string.people__follow__followingStory else Res.string.people__follow__followStory
                MenuLine(stringResource(words), close, isPicked = isFollowing) { actions.follow(!isFollowing) }
            }
            MenuLine(stringResource(Res.string.appStory__reportStory), close, onPick = actions.report)
            if (canBlockWriter(content)) {
                val words = "${stringResource(Res.string.reading__storyPage__blockWriter)} @${content.story.writer.handle}"
                MenuLine(words, close, onPick = actions.block)
            }
        }
    }
}
