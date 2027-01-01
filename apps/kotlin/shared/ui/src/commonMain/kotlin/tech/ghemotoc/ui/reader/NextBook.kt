/*
 * The book to start after the one a reader has just finished (S1-E16-71; the website's
 * StoryEndWayOn.tsx and nextBook.ts, S1-E21-06, board B06).
 * Who calls it: ReaderRepository reads it with a story's last chapter; ChapterEnd draws it.
 * What it calls next: story_series_line() and public_series().
 *
 * The database has already left out the books this reader may not see, so this file only picks.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.text.style.TextAlign
import kotlinx.serialization.builtins.nullable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.PublicSeriesRpc
import tech.ghemotoc.core.database.StorySeriesLineRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.call
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.chapterEndAbout__nextBook__place
import tech.ghemotoc.ui.resources.chapterEndAbout__nextBook__start
import tech.ghemotoc.ui.resources.chapterEndAbout__status__completed
import tech.ghemotoc.ui.resources.chapterEndAbout__status__ongoing
import tech.ghemotoc.ui.series.PublicSeriesAnswer
import tech.ghemotoc.ui.series.PublicSeriesBook
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.story.StorySeriesLine
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * A later book of the same series.
 *
 * @property firstChapterCode the chapter "Start book 2" opens.
 */
data class NextBook(
    val slug: String,
    val title: String,
    val number: Int,
    val isCompleted: Boolean,
    val seriesName: String,
    val firstChapterCode: String,
)

/**
 * The first later book with a chapter to open.
 *
 * @param finishedSlug the address of the book the reader has finished.
 * @return null after the last book, and when the finished book isn't in the list.
 */
fun nextBookAfter(answer: PublicSeriesAnswer, finishedSlug: String): NextBook? {
    val finished = answer.books.find { it.slug == finishedSlug } ?: return null
    return answer.books.filter { it.bookNumber > finished.bookNumber }.firstNotNullOfOrNull { it.startable(answer.series.name) }
}

/** The book as one to start, or null while nothing in it can be read. */
private fun PublicSeriesBook.startable(seriesName: String): NextBook? = firstChapterCode?.let { code ->
    NextBook(slug, title, bookNumber, completionStatus == "completed", seriesName, code)
}

/**
 * Reads the next book of the series [storySlug] is in. Most stories are in no series, so the short
 * question goes first. The next book is an extra: when it can't be read there is none.
 */
internal suspend fun DatabaseCalls.nextBook(storySlug: String): NextBook? {
    val line = call(
        StorySeriesLineRpc.NAME,
        StorySeriesLineRpc.Args(storySlug),
        StorySeriesLineRpc.Args.serializer(),
        StorySeriesLine.serializer().nullable,
    )
    val seriesSlug = (line as? DataResult.Success)?.value?.seriesSlug ?: return null
    val series = call(
        PublicSeriesRpc.NAME,
        PublicSeriesRpc.Args(seriesSlug),
        PublicSeriesRpc.Args.serializer(),
        PublicSeriesAnswer.serializer(),
    )
    return (series as? DataResult.Success)?.let { nextBookAfter(it.value, storySlug) }
}

/**
 * "Start book 2", and under it the book's title and "Ongoing · Book 2 of Salt Mine".
 *
 * @param openBook opens a book: its address and the chapter, or null for its page.
 */
@Composable
internal fun NextBookButton(book: NextBook, openBook: (slug: String, chapterCode: String?) -> Unit) {
    Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
        ButtonGroup {
            MainButton(
                stringResource(Res.string.chapterEndAbout__nextBook__start, book.number.toString()),
                onClick = { openBook(book.slug, book.firstChapterCode) },
            )
        }
        LinkButton(book.title, onClick = { openBook(book.slug, null) }, isCentered = true)
        NextBookFacts(book)
    }
}

/** "Ongoing · Book 2 of Salt Mine". */
@Composable
private fun NextBookFacts(book: NextBook) {
    val state = if (book.isCompleted) Res.string.chapterEndAbout__status__completed else Res.string.chapterEndAbout__status__ongoing
    val place = stringResource(Res.string.chapterEndAbout__nextBook__place, book.number.toString(), book.seriesName)
    FactsText(
        metaLine(stringResource(state), place),
        style = GhemotocText.meta,
        color = GhemotocTokens.colors.meta,
        textAlign = TextAlign.Center,
    )
}
