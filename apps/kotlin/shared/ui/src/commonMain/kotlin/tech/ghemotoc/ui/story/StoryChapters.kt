/*
 * The chapters on a story's page, the ones in the middle folded into one row (S1-E16-18c; boards
 * B01 and B19; the website's StoryChapterList).
 * Who calls it: StoryPage.
 * What it calls next: chapterListRows for what folds; ChapterRow for a chapter; Contents.
 */
package tech.ghemotoc.ui.story

import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.reading__contents__button
import tech.ghemotoc.ui.resources.reading__storyPage__chaptersHeading
import tech.ghemotoc.ui.resources.reading__storyPage__chaptersHeading_poem
import tech.ghemotoc.ui.resources.reading__storyPage__foldRange
import tech.ghemotoc.ui.resources.reading__storyPage__foldRange_poem
import tech.ghemotoc.ui.resources.reading__storyPage__foldRead
import tech.ghemotoc.ui.resources.reading__storyPage__showCount
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The heading and the rows, or nothing before the first chapter.
 *
 * @param isOpen true once the reader asked for the folded chapters.
 * @param onUnfold shows them.
 */
internal fun LazyListScope.storyChapters(
    content: StoryPageContent,
    actions: StoryActions,
    isOpen: Boolean,
    onUnfold: () -> Unit,
) {
    val story = content.story
    if (story.chapters.isEmpty()) return
    item(key = "chapters-heading") {
        PageSection { ChaptersHeading(story.isPoetry, onOpenContents = actions.openContents) }
    }
    val rows = chapterListRows(story.chapters, content.currentChapterCode, isOpen)
    pageRows(rows, key = ::rowKey) { row ->
        when (row) {
            is ChapterListRow.One -> ChapterRow(row.chapter, story, placeOf(row), onOpen = { actions.openChapter(row.chapter.code) })
            is ChapterListRow.Fold -> FoldRow(row, story.isPoetry, onUnfold)
        }
    }
}

/** What tells the rows apart; a fold goes by its first chapter's number. */
private fun rowKey(row: ChapterListRow): String = when (row) {
    is ChapterListRow.One -> row.chapter.code
    is ChapterListRow.Fold -> "fold-${row.from}"
}

/** The page says which chapters are read; the button above already names the one to go on with. */
private fun placeOf(row: ChapterListRow.One): ChapterPlace = if (row.isRead) ChapterPlace.READ else ChapterPlace.AHEAD

/** "Chapters" beside the link to the whole list. */
@Composable
private fun ChaptersHeading(isPoetry: Boolean, onOpenContents: () -> Unit) {
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        val heading = if (isPoetry) {
            Res.string.reading__storyPage__chaptersHeading_poem
        } else {
            Res.string.reading__storyPage__chaptersHeading
        }
        SectionTitle(stringResource(heading), Modifier.weight(1f))
        LinkButton(stringResource(Res.string.reading__contents__button), onOpenContents)
    }
}

/** "Chapters 3 to 12", "Read" when they are, and "Show 10"; the whole row shows them. */
@Composable
private fun FoldRow(fold: ChapterListRow.Fold, isPoetry: Boolean, onUnfold: () -> Unit) {
    val range = if (isPoetry) Res.string.reading__storyPage__foldRange_poem else Res.string.reading__storyPage__foldRange
    ListRow(
        stringResource(range, fold.from, fold.to),
        line = if (fold.isRead) stringResource(Res.string.reading__storyPage__foldRead) else null,
        look = titleLook(),
        onOpen = onUnfold,
        after = {
            Text(
                stringResource(Res.string.reading__storyPage__showCount, fold.count),
                style = GhemotocText.buttonSmall,
                color = GhemotocTokens.colors.link,
            )
        },
    )
}
