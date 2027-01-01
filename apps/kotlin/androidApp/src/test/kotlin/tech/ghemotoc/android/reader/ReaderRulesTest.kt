/*
 * How far through a chapter the reader is (APPS-HUB-3).
 */
package tech.ghemotoc.android.reader

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import tech.ghemotoc.ui.reader.ChapterLength
import tech.ghemotoc.ui.reader.chapterParts
import tech.ghemotoc.ui.reader.isWorthGoingBackTo
import tech.ghemotoc.ui.reader.minutesForWords
import tech.ghemotoc.ui.reader.minutesLeft

class ReaderRulesTest {
    private val length = ChapterLength(chapterParts("a".repeat(100) + "\n\n" + "b".repeat(300)))

    @Test
    fun `the percent counts words, not paragraphs`() {
        assertEquals(0.0, length.percentAt(-1, 0f))
        assertEquals(12.5, length.percentAt(0, 0.5f))
        assertEquals(25.0, length.percentAt(1, 0f))
        assertEquals(100.0, length.percentAt(1, 1f))
        assertEquals(100.0, length.percentAt(2, 0f))
    }

    @Test
    fun `a saved percent opens at the part that holds it`() {
        assertEquals(0, length.partAt(10.0))
        assertEquals(1, length.partAt(60.0))
        assertEquals(1, length.partAt(100.0))
        assertEquals(0, ChapterLength(emptyList()).partAt(50.0))
    }

    @Test
    fun `a saved percent comes back as the same percent`() {
        listOf(3.0, 12.5, 25.0, 40.0, 97.0, 100.0).forEach { saved ->
            assertEquals(saved, length.percentAt(length.partAt(saved), length.shareAt(saved)), absoluteTolerance = 0.01)
        }
        assertEquals(0f, ChapterLength(emptyList()).shareAt(50.0))
    }

    @Test
    fun `minutes left never says nought before the end`() {
        assertEquals(10, minutesLeft(10, 0.0))
        assertEquals(1, minutesLeft(10, 99.0))
        assertNull(minutesLeft(10, 100.0))
    }

    @Test
    fun `a chapter's minutes are counted as the database counts them`() {
        assertEquals(1, minutesForWords(0))
        assertEquals(1, minutesForWords(200))
        assertEquals(2, minutesForWords(201))
    }

    @Test
    fun `the very start and the very end aren't worth going back to`() {
        assertFalse(isWorthGoingBackTo(2.0))
        assertTrue(isWorthGoingBackTo(40.0))
        assertFalse(isWorthGoingBackTo(98.0))
    }
}
