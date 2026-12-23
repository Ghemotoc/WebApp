/*
 * Which chapters fold on a story's page (S1-E16-18c); the same cases as the website's
 * chapterFolding.test.ts.
 */
package tech.ghemotoc.android.story

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue
import tech.ghemotoc.core.api.StoryPageChapterAnswer
import tech.ghemotoc.ui.story.ChapterListRow
import tech.ghemotoc.ui.story.chapterListRows

class ChapterFoldingTest {
    /** A story of [count] numbered chapters, "c-1" and on. */
    private fun chapters(count: Int): List<StoryPageChapterAnswer> {
        val one = storyPage().chapters.first()
        return (1..count).map { one.copy(code = "c-$it", number = it) }
    }

    /** The rows in short: "1", or "3-12" for a fold; a star when it is read. */
    private fun rows(count: Int, placeCode: String? = null, isOpen: Boolean = false): List<String> =
        chapterListRows(chapters(count), placeCode, isOpen).map { row ->
            when (row) {
                is ChapterListRow.One -> "${row.chapter.number}" + if (row.isRead) "*" else ""
                is ChapterListRow.Fold -> "${row.from}-${row.to} (${row.count})" + if (row.isRead) "*" else ""
            }
        }

    @Test
    fun `a long list shows the first two, one row for the rest and the last three`() {
        assertEquals(listOf("1", "2", "3-12 (10)", "13", "14", "15"), rows(15))
    }

    @Test
    fun `a short list never folds, nor does a single chapter in the middle`() {
        assertEquals(listOf("1", "2", "3", "4", "5"), rows(5))
        assertEquals(listOf("1", "2", "3", "4", "5", "6"), rows(6))
        assertEquals(listOf("1", "2", "3-4 (2)", "5", "6", "7"), rows(7))
        assertEquals(emptyList(), rows(0))
    }

    @Test
    fun `the chapter being read stays in sight, and what comes before it is read`() {
        assertEquals(listOf("1*", "2*", "3-6 (4)*", "7", "8-12 (5)", "13", "14", "15"), rows(15, "c-7"))
        assertEquals(listOf("1*", "2*", "3-12 (10)*", "13*", "14", "15"), rows(15, "c-14"))
    }

    @Test
    fun `a chapter left alone beside the one being read shows itself`() {
        assertEquals(listOf("1*", "2*", "3*", "4", "5-12 (8)", "13", "14", "15"), rows(15, "c-4"))
        assertEquals(listOf("1*", "2*", "3", "4-12 (9)", "13", "14", "15"), rows(15, "c-3"))
    }

    @Test
    fun `an opened list shows every chapter`() {
        assertEquals(15, rows(15, isOpen = true).size)
    }

    @Test
    fun `a place in a chapter that is gone changes nothing`() {
        assertEquals(rows(15), rows(15, "c-99"))
    }

    @Test
    fun `a fold says the numbers its chapters show, not their places in the list`() {
        // A prologue comes first, so chapter 2 stands third.
        val withPrologue = chapters(10).map { it.copy(kindNumber = it.number - 1) }
        val fold = chapterListRows(withPrologue, placeCode = null, isOpen = false).filterIsInstance<ChapterListRow.Fold>().single()
        assertTrue(fold.from == 2 && fold.to == 6)
    }
}
