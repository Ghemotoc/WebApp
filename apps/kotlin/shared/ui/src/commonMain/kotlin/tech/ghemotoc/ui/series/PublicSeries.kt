/*
 * A series as its readers see it: the books in order, where this reader is in them, and what the
 * main button opens (S1-E16-39; board B20; Kotlin port of the website's
 * src/features/atlas/lib/seriesFacts.ts).
 * Who calls it: PublicSeriesLoader reads it, PublicSeriesScreen draws it.
 * What it calls next: nothing; every rule here is plain and tested in PublicSeriesTest.
 */
package tech.ghemotoc.ui.series

import kotlinx.serialization.Serializable
import tech.ghemotoc.core.database.LibraryShelf
import tech.ghemotoc.ui.covers.CoverSource
import tech.ghemotoc.ui.home.ContinueTarget
import tech.ghemotoc.ui.home.continueTarget
import tech.ghemotoc.ui.story.StoryLibrary

/** The database's word for a cover the writer drew. */
private const val DRAWN = "drawn"

/** The database's word for a cover the writer uploaded. */
private const val UPLOAD = "upload"

/** The database's word for a story that goes on. */
private const val ONGOING = "ongoing"

/** The ratings from youngest to oldest, so the series takes its oldest book's. */
private val ratingOrder = listOf("all_ages", "13_plus", "16_plus", "18_plus")

/** The answer of public_series(). @property outcome "ok", or "not_found" with nothing else in it. */
@Serializable
data class PublicSeriesAnswer(
    val outcome: String,
    val series: SeriesNameAnswer = SeriesNameAnswer(),
    val writer: SeriesWriterAnswer = SeriesWriterAnswer(),
    val books: List<PublicSeriesBook> = emptyList(),
    val isMine: Boolean = false,
    val inEveryBook: InEveryBookAnswer? = null,
)

/** The series itself. @property id only for a report; never shown. */
@Serializable
data class SeriesNameAnswer(val id: String = "", val slug: String = "", val name: String = "")

/** Whose series it is. */
@Serializable
data class SeriesWriterAnswer(val handle: String = "", val penName: String? = null)

/** What every book shares. @property atlasStorySlug the story whose characters and places open. */
@Serializable
data class InEveryBookAnswer(val atlasStorySlug: String)

/** A cover drawn in the cover maker. */
@Serializable
data class DrawnCoverAnswer(val design: String, val background: String, val accent: String)

/**
 * One book. The database leaves out the books this reader may not see.
 *
 * @property bookNumber its place in the whole series, so book 2 stays book 2 without book 1.
 * @property firstChapterCode null while nothing in it can be read.
 */
@Serializable
data class PublicSeriesBook(
    val storyId: String,
    val slug: String,
    val title: String,
    val bookNumber: Int,
    val completionStatus: String? = null,
    val rating: String? = null,
    val languageCode: String? = null,
    val chapterCount: Int = 0,
    val firstChapterCode: String? = null,
    val coverKind: String? = null,
    val coverStyle: String? = null,
    val titleFont: String? = null,
    val drawnCover: DrawnCoverAnswer? = null,
) {
    /** What the cover rules need. */
    val coverSource: CoverSource
        get() = CoverSource(
            storyId = storyId,
            isDrawn = coverKind == DRAWN,
            design = drawnCover?.design,
            background = drawnCover?.background,
            accent = drawnCover?.accent,
            style = coverStyle,
            titleFont = titleFont,
            uploadedFor = slug.takeIf { coverKind == UPLOAD },
        )
}

/**
 * The page for one reader.
 *
 * @property libraries the reader's shelf and place in each book, in the books' order; null for a
 *   book on no shelf, and for every book of a visitor.
 * @property isFollowing null for a visitor and when it can't be read: then there is no Follow.
 */
data class PublicSeriesContent(
    val answer: PublicSeriesAnswer,
    val isMember: Boolean,
    val libraries: List<StoryLibrary?>,
    val isFollowing: Boolean?,
)

/** "ongoing" while any book is, else "completed". */
fun seriesStatus(books: List<PublicSeriesBook>): String =
    if (books.any { it.completionStatus == ONGOING }) ONGOING else "completed"

/** The oldest rating among the books, so the line never says less than a book holds (S1-E3-06). */
fun seriesRating(books: List<PublicSeriesBook>): String? = books.mapNotNull { it.rating }.maxByOrNull { ratingOrder.indexOf(it) }

/** What the main button does. @property book the book it opens. */
sealed interface SeriesStep {
    val book: PublicSeriesBook

    /** The book from its first chapter. */
    data class Start(override val book: PublicSeriesBook) : SeriesStep

    /** Where the reader stopped, or the chapter after it. */
    data class Continue(override val book: PublicSeriesBook, val target: ContinueTarget) : SeriesStep

    /** The first book again: every book is finished. */
    data class ReadAgain(override val book: PublicSeriesBook) : SeriesStep
}

/** The chapter a step opens. */
val SeriesStep.opens: String
    get() = if (this is SeriesStep.Continue) target.chapterCode else book.firstChapterCode.orEmpty()

/** What the main button opens, or null without a chapter to read. A writer has no button on their own series. */
fun seriesStep(content: PublicSeriesContent): SeriesStep? {
    if (content.answer.isMine) return null
    val books = content.answer.books.zip(content.libraries)
    // Step 1: the latest book the reader stopped in and hasn't finished.
    books.lastOrNull { (_, library) -> library?.place != null && library.shelf != LibraryShelf.FINISHED }?.let { (book, library) ->
        return SeriesStep.Continue(book, continueTarget(checkNotNull(library?.place)))
    }
    // Step 2: else the first book they haven't finished, from its start.
    val openable = books.filter { (book, _) -> book.firstChapterCode != null }
    openable.firstOrNull { (_, library) -> library?.shelf != LibraryShelf.FINISHED }?.let { return SeriesStep.Start(it.first) }
    // Step 3: every book is read, so the first one again.
    return openable.firstOrNull()?.let { SeriesStep.ReadAgain(it.first) }
}
