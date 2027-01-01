/*
 * The rows of a classic we only partly have: the parts to read and, grayed out, the ones that are
 * missing (S1-E16-39; board B21; the website's ClassicContentsList).
 * Who calls it: StoryPage with the first parts, ContentsPage with the whole list.
 * What it calls next: MissingParts for the rows; ChapterRow for a part; the reader through onOpen.
 */
package tech.ghemotoc.ui.story

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.saveable.listSaver
import androidx.compose.ui.text.font.FontWeight
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.RowLook
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.reading__contents__title
import tech.ghemotoc.ui.resources.reading__missingParts__listRange
import tech.ghemotoc.ui.resources.reading__missingParts__notInLibrary
import tech.ghemotoc.ui.resources.reading__missingParts__runCount
import tech.ghemotoc.ui.resources.reading__missingParts__runTitle
import tech.ghemotoc.ui.resources.reading__missingParts__showNext
import tech.ghemotoc.ui.resources.reading__missingParts__showRun
import tech.ghemotoc.ui.resources.reading__storyPage__numberedChapter
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * What the reader has opened in the list.
 *
 * @property openRuns the runs of missing parts shown one by one, by their first number.
 * @property partLimit how many parts the story's page shows.
 */
internal data class PartsShown(val openRuns: Set<Int> = emptySet(), val partLimit: Int = PARTS_PER_LOAD)

/** Keeps the list as it was while the reader is in a part: the limit first, then the open runs. */
internal val PartsShownSaver = listSaver<PartsShown, Int>(
    save = { listOf(it.partLimit) + it.openRuns },
    restore = { PartsShown(partLimit = it.first(), openRuns = it.drop(1).toSet()) },
)

/** "Contents" on the story's page: the first 60 parts, then 60 more at a time. */
internal fun LazyListScope.partsOnPage(
    content: StoryPageContent,
    shown: PartsShown,
    onShow: (PartsShown) -> Unit,
    onOpen: (chapterCode: String) -> Unit,
) {
    val entries = contentsEntries(content.partRows(), content.missing, shown.openRuns)
    val rows = firstParts(entries, shown.partLimit)
    item(key = "chapters-heading") { PageSection { SectionTitle(stringResource(Res.string.reading__contents__title)) } }
    partRows(rows, content, onOpenRun = { onShow(shown.copy(openRuns = shown.openRuns + it)) }, onOpen)
    if (rows.sumOfParts() < entries.sumOfParts()) {
        item(key = "more-parts") {
            PageSection {
                MoreParts(rows.sumOfParts(), entries.sumOfParts()) { onShow(shown.copy(partLimit = shown.partLimit + PARTS_PER_LOAD)) }
            }
        }
    }
}

/** The rows themselves. */
internal fun LazyListScope.partRows(
    entries: List<ContentsEntry>,
    content: StoryPageContent,
    onOpenRun: (firstNumber: Int) -> Unit,
    onOpen: (chapterCode: String) -> Unit,
) = pageRows(entries, key = { "part-${it.partNumber}" }) { entry ->
    when (entry) {
        is ContentsEntry.Part -> {
            val place = placeInContents(entry.row, content.currentChapterCode)
            ChapterRow(entry.row.chapter, content.story, place, onOpen = { onOpen(entry.row.chapter.code) })
        }
        is ContentsEntry.Missing -> MissingRow(entry, content.story)
        is ContentsEntry.Run -> RunRow(entry, content.story, onOpen = { onOpenRun(entry.partNumber) })
    }
}

/** The parts to read, with which are read. */
internal fun StoryPageContent.partRows(): List<ChapterListRow.One> =
    chapterListRows(story.chapters, currentChapterCode, isOpen = true).filterIsInstance<ChapterListRow.One>()

/** "3. Floare albastră" and "Not in the library"; it opens nothing. */
@Composable
private fun MissingRow(part: ContentsEntry.Missing, story: StoryPageAnswer) = ListRow(
    stringResource(Res.string.reading__storyPage__numberedChapter, part.partNumber, part.title),
    line = null,
    look = missingLook(story),
    onOpen = null,
    end = RowEnd(stringResource(Res.string.reading__missingParts__notInLibrary)),
)

/** "4 to 9", "6 not in the library" and "Show 6"; the whole row shows them. */
@Composable
private fun RunRow(run: ContentsEntry.Run, story: StoryPageAnswer, onOpen: () -> Unit) = ListRow(
    stringResource(Res.string.reading__missingParts__runTitle, run.partNumber, run.lastNumber),
    line = pluralStringResource(Res.plurals.reading__missingParts__runCount, run.partCount, run.partCount),
    look = missingLook(story),
    onOpen = onOpen,
    after = {
        Text(
            pluralStringResource(Res.plurals.reading__missingParts__showRun, run.partCount, run.partCount),
            style = GhemotocText.buttonSmall,
            color = GhemotocTokens.colors.link,
        )
    },
)

/** A missing part is lighter than one to read; its words at the end say it too, so color isn't alone. */
@Composable
private fun missingLook(story: StoryPageAnswer) = RowLook(
    GhemotocText.titleRow.inLanguage(story.languageCode).copy(fontWeight = FontWeight.Normal),
    GhemotocTokens.colors.meta,
    GhemotocText.meta,
)

/** "Parts 1 to 60 of 495" and "Show the next 60". */
@Composable
private fun MoreParts(shown: Int, count: Int, onMore: () -> Unit) {
    Column {
        Text(
            stringResource(Res.string.reading__missingParts__listRange, shown, count),
            style = GhemotocText.meta,
            color = GhemotocTokens.colors.meta,
        )
        LinkButton(stringResource(Res.string.reading__missingParts__showNext, minOf(PARTS_PER_LOAD, count - shown)), onMore)
    }
}
