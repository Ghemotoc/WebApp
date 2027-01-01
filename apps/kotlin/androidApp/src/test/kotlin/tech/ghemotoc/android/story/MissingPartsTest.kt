/* The missing parts of a classic, in their place (S1-E16-39; board B21; the website's missingParts.test.ts). */
package tech.ghemotoc.android.story

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import tech.ghemotoc.ui.story.ChapterListRow
import tech.ghemotoc.ui.story.ContentsEntry
import tech.ghemotoc.ui.story.MissingPart
import tech.ghemotoc.ui.story.contentsEntries
import tech.ghemotoc.ui.story.firstParts
import tech.ghemotoc.ui.story.sumOfParts

class MissingPartsTest {
    /** The five chapters of the test story. */
    private val rows = storyPage().chapters.map { ChapterListRow.One(it, isRead = false) }

    /** [count] parts missing after the chapter at [position]. */
    private fun missingAfter(position: Int, count: Int) = (1..count).map { MissingPart(position, "Missing $position.$it") }

    @Test
    fun `one or two missing parts stand by themselves, and the numbers count them`() {
        val entries = contentsEntries(rows, missingAfter(position = 1, count = 2))
        assertEquals(listOf(1, 2, 3, 4, 5, 6, 7), entries.map { it.partNumber })
        assertEquals("Missing 1.1", assertIs<ContentsEntry.Missing>(entries[1]).title)
        val second = assertIs<ContentsEntry.Part>(entries[3])
        assertEquals("c-2", second.row.chapter.code)
        assertEquals(4, second.row.chapter.kindNumber)
    }

    @Test
    fun `three or more fold into one row, until the reader opens it`() {
        val missing = missingAfter(position = 2, count = 6)
        val run = assertIs<ContentsEntry.Run>(contentsEntries(rows, missing)[2])
        assertEquals(3 to 8, run.partNumber to run.lastNumber)
        val opened = contentsEntries(rows, missing, openRuns = setOf(3))
        assertEquals(6, opened.filterIsInstance<ContentsEntry.Missing>().size)
    }

    @Test
    fun `parts before the first chapter come first`() {
        val entries = contentsEntries(rows, missingAfter(position = 0, count = 3))
        assertIs<ContentsEntry.Run>(entries.first())
        assertEquals(4, entries[1].partNumber)
    }

    @Test
    fun `a long run is cut where the page stops`() {
        val entries = contentsEntries(rows, missingAfter(position = 1, count = 100))
        val shown = firstParts(entries, limit = 60)
        assertEquals(60, shown.sumOfParts())
        assertEquals(60, assertIs<ContentsEntry.Run>(shown.last()).lastNumber)
        assertEquals(105, firstParts(entries, limit = 120).sumOfParts())
    }

    @Test
    fun `a complete work lists its chapters alone`() {
        assertEquals(rows.size, contentsEntries(rows, emptyList()).size)
    }
}
