/*
 * The bars over and under a chapter (APPS-HUB-3; boards B02 and X11).
 * Who calls it: ReaderPage.
 * What it calls next: ReaderActions.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.IconButton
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
import tech.ghemotoc.ui.components.MenuLine
import tech.ghemotoc.ui.components.MoreOptionsButton
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appReader__about
import tech.ghemotoc.ui.resources.appReader__contents
import tech.ghemotoc.ui.resources.appReader__textButton
import tech.ghemotoc.ui.resources.reading__storyPage__reportShort
import tech.ghemotoc.ui.resources.sharing__button__button
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** What the reader's buttons do. */
class ReaderActions(
    val openChapter: (String) -> Unit,
    val openText: () -> Unit,
    val openContents: () -> Unit,
    val openAbout: () -> Unit,
    val openStory: () -> Unit,
    val share: () -> Unit,
    val report: () -> Unit,
    val like: (Boolean) -> Unit,
)

/** The button's two letters. They are a drawing of text sizes, not a word, so they stay the same in every language. */
private const val TEXT_SIGN = "Aa"

/** Back, the chapter's name, the text settings and the menu. */
@Composable
internal fun ReaderBar(chapter: ChapterAnswer, pageColour: Color, actions: ReaderActions) {
    ScreenTopBar(titleOf(chapter), chapter.story.title, chapter.story.languageCode, pageColour) {
        val spokenName = stringResource(Res.string.appReader__textButton)
        IconButton(actions.openText, Modifier.size(GhemotocSize.touch).semantics { contentDescription = spokenName }) {
            Text(
                TEXT_SIGN,
                Modifier.clearAndSetSemantics { },
                style = GhemotocText.label,
                color = GhemotocTokens.colors.onCard,
            )
        }
        ReaderMenu(chapter, actions)
    }
}

/** Contents, About this story, Share and Report. */
@Composable
private fun ReaderMenu(chapter: ChapterAnswer, actions: ReaderActions) {
    var isOpen by remember { mutableStateOf(false) }
    val close = { isOpen = false }
    Box {
        MoreOptionsButton { isOpen = true }
        DropdownMenu(expanded = isOpen, onDismissRequest = close, containerColor = GhemotocTokens.colors.paper) {
            MenuLine(stringResource(Res.string.appReader__contents), GhemotocIcons.List, close, onPick = actions.openContents)
            MenuLine(stringResource(Res.string.appReader__about), GhemotocIcons.Info, close, onPick = actions.openAbout)
            MenuLine(stringResource(Res.string.sharing__button__button), GhemotocIcons.Share, close, onPick = actions.share)
            // Writers can't report their own chapter.
            if (chapter.isOwner != true) {
                MenuLine(stringResource(Res.string.reading__storyPage__reportShort), GhemotocIcons.Flag, close, onPick = actions.report)
            }
        }
    }
}

/**
 * The line that fills as the reader goes, with the minutes left beside it.
 *
 * @param isWhole false while the bars are hidden: only a thin line at the edge stays (board X11).
 */
@Composable
internal fun ReaderFoot(chapter: ChapterAnswer, percent: Int, pageColour: Color, isWhole: Boolean, modifier: Modifier = Modifier) {
    // Empty over a first part: the end of what a visitor can read is not the end of the chapter.
    val shownPercent = if (chapter.isFirstPartOnly) 0 else percent
    Box(modifier.fillMaxWidth().background(pageColour).windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Bottom))) {
        if (isWhole) {
            Row(
                Modifier.fillMaxWidth()
                    .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
                    .heightIn(min = GhemotocSize.progressBar).padding(horizontal = GhemotocSpace.section, vertical = GhemotocSpace.small),
                horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                ProgressLine(shownPercent, Modifier.weight(1f).clip(RoundedCornerShape(GhemotocFixed.cornerProgress)))
                Text(progressWords(chapter, percent), style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
            }
        } else {
            ProgressLine(shownPercent, Modifier.fillMaxWidth())
        }
    }
}

/** The line, filled as far as the reader has come. */
@Composable
private fun ProgressLine(percent: Int, modifier: Modifier) {
    val colors = GhemotocTokens.colors
    Box(modifier.height(GhemotocFixed.progressLine).background(colors.border)) {
        Box(Modifier.fillMaxWidth(percent / FULLY_READ.toFloat()).height(GhemotocFixed.progressLine).background(colors.progressFrom))
    }
}
