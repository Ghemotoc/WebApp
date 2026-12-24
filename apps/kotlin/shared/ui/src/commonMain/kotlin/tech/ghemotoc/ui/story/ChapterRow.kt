/*
 * One chapter as a row: its name and when it came out (APPS-HUB-2; boards B01 and B22).
 * Who calls it: StoryPage for the newest ones, ContentsScreen for all.
 * What it calls next: the reader, through onOpen.
 */
package tech.ghemotoc.ui.story

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.core.api.StoryPageChapterAnswer
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.reading__contents__youAreHere
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.timeAtEnd
import tech.ghemotoc.ui.theme.GhemotocText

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
    val isOut = chapter.status == StoryPageChapterAnswer.Status.PUBLISHED
    ListRow(
        chapterTitle(chapter, story.isPoetry),
        line = null,
        look = titleLook(GhemotocText.titleRow.inLanguage(story.languageCode)),
        onOpen = if (isOut) onOpen else null,
        modifier = Modifier.semantics(mergeDescendants = true) { if (isCurrent) selected = true },
        end = chapterEnd(chapter, isCurrent),
    )
}

/** "You are here", "Draft", "Scheduled" or when it came out; the whole of it for screen readers. */
@Composable
private fun chapterEnd(chapter: StoryPageChapterAnswer, isCurrent: Boolean): RowEnd? {
    val facts = chapterFacts(chapter)
    if (isCurrent) {
        val here = stringResource(Res.string.reading__contents__youAreHere)
        return RowEnd(here, spoken = metaLine(here, facts))
    }
    if (chapter.status != StoryPageChapterAnswer.Status.PUBLISHED) return RowEnd(facts)
    return timeAtEnd(chapter.publishedAt) { facts }
}
