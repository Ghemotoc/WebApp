/*
 * The bars over and under a chapter (APPS-HUB-3; boards B02 and X11).
 * Who calls it: ReaderPage and TextPage; GuidePage for the text button.
 * What it calls next: ReaderActions.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.ui.comments.CommentCounter
import tech.ghemotoc.ui.components.AppleBarSpot
import tech.ghemotoc.ui.components.IconButtonBox
import tech.ghemotoc.ui.components.LocalAppleBarButtons
import tech.ghemotoc.ui.components.MenuLine
import tech.ghemotoc.ui.components.MoreOptionsButton
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.notes.ChapterNotes
import tech.ghemotoc.ui.notes.ChosenWords
import tech.ghemotoc.ui.passage.PassageActions
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appReader__textButton
import tech.ghemotoc.ui.resources.editions__readInList
import tech.ghemotoc.ui.resources.reading__storyPage__reportShort
import tech.ghemotoc.ui.resources.sharing__button__button
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * What the reader's buttons do.
 *
 * @property notes null where nobody can leave one, as for a visitor.
 * @property passages what can be done with selected words.
 */
class ReaderActions(
    val openChapter: (String) -> Unit,
    val openText: () -> Unit,
    val openLanguages: () -> Unit,
    val openStory: () -> Unit,
    val openBook: (slug: String, chapterCode: String?) -> Unit,
    val share: () -> Unit,
    val report: () -> Unit,
    val like: (Boolean) -> Unit,
    val comments: CommentCounter,
    val openComments: () -> Unit,
    val notes: NoteActions? = null,
    val passages: PassageActions = PassageActions(),
    val thank: () -> Unit = {},
)

/**
 * The notes beside the text (S1-E16-36).
 *
 * @property counts the numbers.
 * @property open opens the notes of the part at an index, on some of its words or on the whole.
 */
class NoteActions(val counts: ChapterNotes, val open: (index: Int, words: ChosenWords?) -> Unit)

/** The button's two letters. They are a drawing of text sizes, not a word, so they stay the same in every language. */
private const val TEXT_SIGN = "Aa"

/**
 * Back, the chapter's name, the text settings and the menu.
 *
 * @param hasOwnHead true for a recipe and a guide, whose name stands over the text: the bar then
 * says where it is in the book.
 */
@Composable
internal fun ReaderBar(chapter: ChapterAnswer, pageColour: Color, actions: ReaderActions, hasOwnHead: Boolean = false) {
    val title = if (hasOwnHead) placeInBook(chapter) else titleOf(chapter)
    ScreenTopBar(title, titleLanguage = chapter.story.languageCode, background = pageColour, titleStyle = GhemotocText.label) {
        TextSettingsButton(actions.openText)
        ReaderMenu(chapter, actions)
    }
}

/** "Aa": opens the text size, the page and the font. */
@Composable
internal fun TextSettingsButton(onOpen: () -> Unit) {
    val spokenName = stringResource(Res.string.appReader__textButton)
    LocalAppleBarButtons.current?.let { return AppleBarSpot(it, icon = null, spokenName, onOpen, words = TEXT_SIGN) }
    IconButtonBox(onOpen, Modifier.semantics { contentDescription = spokenName }) {
        Text(
            TEXT_SIGN,
            Modifier.clearAndSetSemantics { },
            style = GhemotocText.titleBar,
            color = GhemotocTokens.colors.onCard,
        )
    }
}

/** Read in, Share and Report. The list of chapters is on the story's page. */
@Composable
private fun ReaderMenu(chapter: ChapterAnswer, actions: ReaderActions) {
    var isOpen by remember { mutableStateOf(false) }
    val close = { isOpen = false }
    Box {
        MoreOptionsButton { isOpen = true }
        DropdownMenu(expanded = isOpen, onDismissRequest = close, containerColor = GhemotocTokens.colors.paper) {
            if (chapter.readableEditions.size > 1) {
                MenuLine(stringResource(Res.string.editions__readInList), close, onPick = actions.openLanguages)
            }
            MenuLine(stringResource(Res.string.sharing__button__button), close, onPick = actions.share)
            // Writers can't report their own chapter.
            if (chapter.isOwner != true) {
                MenuLine(stringResource(Res.string.reading__storyPage__reportShort), close, onPick = actions.report)
            }
        }
    }
}

/**
 * The line that fills as the reader goes, with the minutes left under it.
 *
 * Once the text is read, and under a first part, only the strip behind the phone's own bar stays:
 * there is nothing left to count.
 *
 * @param words what is left, such as "9 min left", or null when only the strip stays.
 * @param isWhole false while the bars are hidden: only a thin line at the edge stays (board X11).
 */
@Composable
internal fun ReaderFoot(words: String?, percent: Int, pageColour: Color, isWhole: Boolean, modifier: Modifier = Modifier) {
    Box(modifier.fillMaxWidth().background(pageColour).windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Bottom))) {
        if (words == null) return@Box
        if (isWhole) {
            Column(
                Modifier.fillMaxWidth()
                    .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
                    .heightIn(min = GhemotocSize.progressBar).padding(horizontal = GhemotocSpace.section, vertical = GhemotocSpace.small),
                verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
                horizontalAlignment = Alignment.CenterHorizontally,
            ) {
                ProgressLine(percent, Modifier.fillMaxWidth().clip(RoundedCornerShape(GhemotocFixed.cornerProgress)))
                Text(words, style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
            }
        } else {
            ProgressLine(percent, Modifier.fillMaxWidth())
        }
    }
}

/** The line, filled as far as the reader has come, in the main button's raspberry by day and at night. */
@Composable
private fun ProgressLine(percent: Int, modifier: Modifier) {
    val colors = GhemotocTokens.colors
    Box(modifier.height(GhemotocFixed.progressLine).background(colors.border)) {
        Box(Modifier.fillMaxWidth(percent / FULLY_READ.toFloat()).height(GhemotocFixed.progressLine).background(colors.plumFrom))
    }
}
