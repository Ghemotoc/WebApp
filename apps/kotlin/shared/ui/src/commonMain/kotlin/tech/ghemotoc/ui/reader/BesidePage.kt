/*
 * The notes and the comments of the chapter on screen: in a panel beside the text from 1000 wide,
 * and over it in a narrower window (S1-E16-36; board B03).
 * Who calls it: ReaderScreen, once per chapter.
 * What it calls next: ReaderNotes for the notes that are open; NotesWindow and CommentsPanel.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.ui.comments.CommentedChapter
import tech.ghemotoc.ui.comments.CommentsPanel
import tech.ghemotoc.ui.components.canOpenSideMenu
import tech.ghemotoc.ui.components.rememberCopyText
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.notes.NotesWindow
import tech.ghemotoc.ui.notes.ReaderNotes
import tech.ghemotoc.ui.notes.readerNotes
import tech.ghemotoc.ui.passage.PassageActions
import tech.ghemotoc.ui.platform.OnSystemBack
import tech.ghemotoc.ui.platform.rememberShareText

/**
 * What stands beside the text. One thing at a time: the notes take the comments' place and back.
 *
 * @property chapter the chapter.
 * @property notes its notes.
 * @property areCommentsOpen the comments are in the panel.
 * @property openComments opens them there, or null where they have a page of their own.
 * @property close closes whatever is open.
 */
internal class BesidePage(
    val chapter: CommentedChapter,
    val notes: ReaderNotes,
    val areCommentsOpen: Boolean,
    val openComments: (() -> Unit)?,
    val close: () -> Unit,
)

/** Keeps what is open beside the chapter. */
@Composable
internal fun besidePage(content: ReaderContent.Chapter, text: ReaderText, model: ReaderViewModel, address: ReaderAddress): BesidePage {
    // The same width from which the app's own menu has room to stand open.
    val hasPanel = canOpenSideMenu(windowSize())
    var areCommentsWanted by rememberSaveable { mutableStateOf(false) }
    val notes = readerNotes(content, text, model.notes, address, hasPanel)
    return BesidePage(
        CommentedChapter(address.storySlug, address.chapterCode),
        notes,
        areCommentsOpen = hasPanel && areCommentsWanted && notes.open == null,
        openComments = if (!hasPanel) {
            null
        } else {
            {
                if (notes.open != null) notes.close()
                areCommentsWanted = true
            }
        },
        close = {
            if (notes.open != null) notes.close()
            areCommentsWanted = false
        },
    )
}

/** The page with its panel, or with the window over it. */
@Composable
internal fun PageWithPanel(beside: BesidePage, page: @Composable () -> Unit) {
    val open = beside.notes.open
    val hasPanel = beside.areCommentsOpen || open?.isBesidePage == true
    Row {
        // The panel already keeps clear of the screen's end.
        val edge = if (hasPanel) Modifier.consumeWindowInsets(WindowInsets.safeDrawing.only(WindowInsetsSides.End)) else Modifier
        Box(Modifier.weight(1f).then(edge)) { page() }
        if (hasPanel) OnSystemBack(beside.close)
        if (beside.areCommentsOpen) CommentsPanel(beside.chapter, beside.close)
        // Other words, or another paragraph, start again with nothing chosen.
        if (open != null) key(open.chapter.place, open.startWith) { NotesWindow(open, beside.close) }
    }
}

/** What this reader can do with the words they select. @param onQuote opens the quote card with the words. */
@Composable
internal fun passageActions(
    content: ReaderContent.Chapter,
    model: ReaderViewModel,
    notes: NoteActions?,
    onQuote: (String) -> Unit,
): PassageActions {
    val chapter = content.answer
    val copy = rememberCopyText()
    val share = rememberShareText()
    val maySharePassages by model.sharing.isAllowed.collectAsState()
    // Only a member may share a passage, so a visitor's app doesn't ask.
    LaunchedEffect(model.sharing, content.isMember) { if (content.isMember) model.sharing.ask() }
    return PassageActions(
        note = notes?.open,
        // The same answer covers both: the writer's switch and the rating.
        quote = if (maySharePassages) { _, words -> onQuote(words.text.trim()) } else null,
        // A writer's own words aren't copied; a classic belongs to everybody (S1-E4-06, as on the website).
        copy = copy.takeIf { chapter.story.writer.classicAuthor != null },
        share = notes?.takeIf { maySharePassages }?.let {
            { index -> it.counts.blockAt(index)?.let { block -> share(model.sharing.linkTo(block, GhemotocBrand.siteUrl)) } }
        },
        meaning = model.lookUpIn(chapter.story.languageCode),
    )
}
