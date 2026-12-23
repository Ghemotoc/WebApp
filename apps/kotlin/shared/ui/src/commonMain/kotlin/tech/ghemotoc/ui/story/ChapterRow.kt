/*
 * One chapter as a row: its name, when it came out and an arrow (APPS-HUB-2; boards B01 and B22).
 * Who calls it: StoryPage for the newest ones, ContentsScreen for all.
 * What it calls next: the reader, through onOpen.
 */
package tech.ghemotoc.ui.story

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.core.api.StoryPageChapterAnswer
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.reading__contents__youAreHere
import tech.ghemotoc.ui.stories.ForwardArrow
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The row. A draft or scheduled chapter, which only its writer sees, can't be opened here.
 *
 * @param isCurrent true for the chapter the reader is at.
 */
@Composable
internal fun ChapterRow(
    chapter: StoryPageChapterAnswer,
    story: StoryPageAnswer,
    isCurrent: Boolean,
    onOpen: () -> Unit,
) {
    val colors = GhemotocTokens.colors
    val isOut = chapter.status == StoryPageChapterAnswer.Status.PUBLISHED
    val tap = if (isOut) Modifier.clickable(role = Role.Button, onClick = onOpen) else Modifier
    val here = if (isCurrent) stringResource(Res.string.reading__contents__youAreHere) else null
    Column(Modifier.fillMaxWidth().then(tap).semantics(mergeDescendants = true) { if (isCurrent) selected = true }) {
        Row(
            Modifier.fillMaxWidth().heightIn(min = GhemotocSize.row).padding(vertical = GhemotocSpace.rowEnds),
            horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.large),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Column(Modifier.weight(1f)) {
                Text(
                    chapterTitle(chapter, story.isPoetry),
                    style = GhemotocText.titleRow.inLanguage(story.languageCode),
                    color = colors.heading,
                )
                Text(metaLine(here, chapterFacts(chapter)), style = GhemotocText.meta, color = colors.meta)
            }
            if (isOut) ForwardArrow()
        }
        HorizontalDivider(color = colors.border)
    }
}
