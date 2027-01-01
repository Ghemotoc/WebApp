/*
 * The menu at the end of a chapter's row, and the two questions it asks (S1-E16-14; board D03b of
 * 23 Dec 2026; the website's ChapterRowActions.tsx).
 * Who calls it: StoryChaptersScreen, for every chapter while writing is on.
 * What it calls next: ChapterMenuActions, which WriteViewModel carries out; the website's preview.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.layout.Box
import androidx.compose.material3.DropdownMenu
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.platform.LocalUriHandler
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.ChapterChange
import tech.ghemotoc.data.ChapterStage
import tech.ghemotoc.data.MyChapter
import tech.ghemotoc.data.MyStory
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.MenuLine
import tech.ghemotoc.ui.components.MoreOptionsButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.components.rememberCopyText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__row__deleteBody
import tech.ghemotoc.ui.resources.appWrite__row__menu
import tech.ghemotoc.ui.resources.appWrite__row__moveEarlier
import tech.ghemotoc.ui.resources.appWrite__row__moveLater
import tech.ghemotoc.ui.resources.editor__poem__rating
import tech.ghemotoc.ui.resources.manageChapters__copyLink
import tech.ghemotoc.ui.resources.manageChapters__deleteDialog__confirm
import tech.ghemotoc.ui.resources.manageChapters__deleteDialog__keep
import tech.ghemotoc.ui.resources.manageChapters__deleteDialog__title
import tech.ghemotoc.ui.resources.manageChapters__moveDialog__body
import tech.ghemotoc.ui.resources.manageChapters__moveDialog__confirm
import tech.ghemotoc.ui.resources.manageChapters__moveDialog__keep
import tech.ghemotoc.ui.resources.manageChapters__moveDialog__title
import tech.ghemotoc.ui.resources.manageChapters__preview
import tech.ghemotoc.ui.resources.manageChapters__unpublish
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * What the menu can do.
 *
 * @property change moves, unpublishes or deletes a chapter.
 * @property linkCopied its link is on the clipboard.
 */
internal class ChapterMenuActions(val change: (MyChapter, ChapterChange) -> Unit, val linkCopied: () -> Unit)

/** The three dots, their menu, and the question the last pick needs. */
@Composable
internal fun ChapterMenu(chapter: MyChapter, story: MyStory, actions: ChapterMenuActions) {
    var isOpen by remember { mutableStateOf(false) }
    var isRating by rememberSaveable(chapter.code) { mutableStateOf(false) }
    var asking by rememberSaveable(chapter.code) { mutableStateOf<ChapterChange?>(null) }
    val ask = { change: ChapterChange -> if (needsAnswer(chapter, change)) asking = change else actions.change(chapter, change) }
    Box {
        MoreOptionsButton(stringResource(Res.string.appWrite__row__menu, nameOf(chapter, story))) { isOpen = true }
        DropdownMenu(expanded = isOpen, onDismissRequest = { isOpen = false }, containerColor = GhemotocTokens.colors.paper) {
            MenuLines(chapter, story, close = { isOpen = false }, ask, actions.linkCopied)
            // Only a poem has a rating of its own; a chapter follows its book.
            if (story.isPoetry) MenuLine(stringResource(Res.string.editor__poem__rating), { isOpen = false }) { isRating = true }
        }
    }
    if (isRating) ChapterRatingWindow(chapter, story) { isRating = false }
    asking?.let { change ->
        ChangeQuestion(chapter, story, change, onClose = { asking = null }) {
            asking = null
            actions.change(chapter, change)
        }
    }
}

/** A deletion is asked about, and so is the order readers already know. */
private fun needsAnswer(chapter: MyChapter, change: ChapterChange): Boolean = when (change) {
    ChapterChange.Delete -> true
    ChapterChange.MoveEarlier, ChapterChange.MoveLater -> chapter.stage == ChapterStage.Published
    ChapterChange.Unpublish -> false
}

/** The lines that fit this chapter, in the board's order. */
@Composable
private fun MenuLines(chapter: MyChapter, story: MyStory, close: () -> Unit, ask: (ChapterChange) -> Unit, onCopied: () -> Unit) {
    val browser = LocalUriHandler.current
    val copy = rememberCopyText()
    val isPublished = chapter.stage == ChapterStage.Published
    MenuLine(stringResource(Res.string.manageChapters__preview), close) {
        browser.openUri(WriterPages.preview(story.slug, chapter.code))
    }
    if (isPublished) {
        MenuLine(stringResource(Res.string.manageChapters__copyLink), close) {
            copy("${GhemotocBrand.siteUrl}/s/${story.slug}/${chapter.code}")
            onCopied()
        }
    }
    if (chapter != story.chapters.first()) {
        MenuLine(stringResource(Res.string.appWrite__row__moveEarlier), close) { ask(ChapterChange.MoveEarlier) }
    }
    if (chapter != story.chapters.last()) {
        MenuLine(stringResource(Res.string.appWrite__row__moveLater), close) { ask(ChapterChange.MoveLater) }
    }
    if (isPublished) MenuLine(stringResource(Res.string.manageChapters__unpublish), close) { ask(ChapterChange.Unpublish) }
    MenuLine(stringResource(Res.string.manageChapters__deleteDialog__confirm), close) { ask(ChapterChange.Delete) }
}

/** "Delete …?" or "Change the order readers see?", with what follows from it. */
@Composable
private fun ChangeQuestion(chapter: MyChapter, story: MyStory, change: ChapterChange, onClose: () -> Unit, onConfirm: () -> Unit) {
    val isDeletion = change == ChapterChange.Delete
    val name = chapter.title.trim().ifEmpty { placeNameOf(chapter, story) }
    val title = if (isDeletion) {
        stringResource(Res.string.manageChapters__deleteDialog__title, name)
    } else {
        stringResource(Res.string.manageChapters__moveDialog__title)
    }
    val confirm = if (isDeletion) Res.string.manageChapters__deleteDialog__confirm else Res.string.manageChapters__moveDialog__confirm
    val keep = if (isDeletion) Res.string.manageChapters__deleteDialog__keep else Res.string.manageChapters__moveDialog__keep
    WindowPage(
        title,
        onClose,
        buttons = {
            MainButton(stringResource(confirm), onConfirm)
            QuietButton(stringResource(keep), onClose)
        },
    ) {
        if (isDeletion) {
            WindowText(stringResource(Res.string.appWrite__row__deleteBody, GhemotocBrand.siteDomain))
        } else if (chapter.kind == PLAIN_CHAPTER) {
            // A prologue and other named parts have no number that could change.
            WindowText(stringResource(Res.string.manageChapters__moveDialog__body, name, story.numberAfter(chapter, change)))
        }
    }
}

/** The number readers see after the move. Passing a prologue, which has none, changes nothing. */
internal fun MyStory.numberAfter(chapter: MyChapter, change: ChapterChange): Int {
    val step = if (change == ChapterChange.MoveEarlier) -1 else 1
    val passed = chapters.getOrNull(chapters.indexOf(chapter) + step)
    return if (passed?.kind == chapter.kind) numberOf(chapter) + step else numberOf(chapter)
}
