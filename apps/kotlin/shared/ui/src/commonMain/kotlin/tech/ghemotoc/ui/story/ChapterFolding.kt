/*
 * Which chapters of a long story fold into one row on its page (S1-E16-18c; Kotlin port of the
 * website's src/features/reading/lib/chapterFolding.ts: change that file first).
 * Who calls it: StoryChapters.
 * What it calls next: nothing; every function here is plain and tested in ChapterFoldingTest.
 *
 * The page lists the first two chapters, one row for the ones between, and the last three. The
 * reader's own chapter always stays in sight, so the fold can split in two around it. A single
 * chapter never folds: its row would take as much room as the chapter.
 */
package tech.ghemotoc.ui.story

import tech.ghemotoc.core.api.StoryPageChapterAnswer

/** How many chapters stay in sight at the top of the list. */
private const val CHAPTERS_KEPT_FIRST = 2

/** How many chapters stay in sight at the end. */
private const val CHAPTERS_KEPT_LAST = 3

/** The fewest chapters one row stands in for. */
private const val SMALLEST_FOLD = 2

/** One row of the chapter list. */
sealed interface ChapterListRow {
    /** A chapter. @property isRead true when it comes before the reader's own chapter. */
    data class One(val chapter: StoryPageChapterAnswer, val isRead: Boolean) : ChapterListRow

    /**
     * The chapters between two others; a tap shows them.
     *
     * @property from the first one's number, as its own row would say it.
     * @property to the last one's number.
     * @property isRead true when the reader has passed all of them.
     */
    data class Fold(val from: Int, val to: Int, val count: Int, val isRead: Boolean) : ChapterListRow
}

/**
 * The rows, in reading order.
 *
 * @param placeCode the chapter the reader is at, or null before they start.
 * @param isOpen true once the reader asked for the folded chapters.
 */
fun chapterListRows(
    chapters: List<StoryPageChapterAnswer>,
    placeCode: String?,
    isOpen: Boolean,
): List<ChapterListRow> {
    val placeIndex = chapters.indexOfFirst { it.code == placeCode }
    val folds = if (isOpen) emptyList() else chapterFolds(chapters.size, placeIndex)
    val rows = mutableListOf<ChapterListRow>()
    chapters.forEachIndexed { index, chapter ->
        val fold = folds.firstOrNull { index in it }
        when {
            fold == null -> rows += ChapterListRow.One(chapter, isRead = index < placeIndex)
            // Only the first folded chapter adds the row that stands for all of them.
            index == fold.first -> rows += foldRow(chapters.slice(fold), isRead = fold.last < placeIndex)
        }
    }
    return rows
}

/**
 * The runs of hidden chapters, as positions in the list.
 *
 * @param placeIndex the position of the reader's chapter, or -1 when they have none here.
 */
private fun chapterFolds(count: Int, placeIndex: Int): List<IntRange> {
    // Step 1: everything between the first two and the last three can fold.
    val between = CHAPTERS_KEPT_FIRST until count - CHAPTERS_KEPT_LAST
    // Step 2: the reader's own chapter cuts that run in two.
    val runs = if (placeIndex in between) {
        listOf(between.first until placeIndex, placeIndex + 1..between.last)
    } else {
        listOf(between)
    }
    return runs.filter { it.count() >= SMALLEST_FOLD }
}

/** The row that stands for [hidden]. */
private fun foldRow(hidden: List<StoryPageChapterAnswer>, isRead: Boolean) =
    ChapterListRow.Fold(hidden.first().shownNumber, hidden.last().shownNumber, hidden.size, isRead)

/** The number a chapter's row says: its place among those of its kind. */
private val StoryPageChapterAnswer.shownNumber: Int get() = kindNumber ?: number
