/* Which book comes after a finished one (S1-E16-71; the same rule as the website's nextBook.ts, S1-E21-06). */
package tech.ghemotoc.android.reader

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import tech.ghemotoc.ui.reader.nextBookAfter
import tech.ghemotoc.ui.series.PublicSeriesAnswer
import tech.ghemotoc.ui.series.PublicSeriesBook
import tech.ghemotoc.ui.series.SeriesNameAnswer

class NextBookTest {
    /** Book [number] of a series; without [firstChapter] nobody can start it yet. */
    private fun book(number: Int, firstChapter: String? = "first-$number", status: String? = null) =
        PublicSeriesBook("id-$number", "book-$number", "Book $number", number, status, firstChapterCode = firstChapter)

    private fun seriesOf(vararg books: PublicSeriesBook) =
        PublicSeriesAnswer("ok", SeriesNameAnswer(name = "Salt Mine"), books = books.toList())

    @Test
    fun `the book after the finished one comes next`() {
        val next = nextBookAfter(seriesOf(book(1), book(2, status = "completed"), book(3)), "book-1")
        assertEquals("book-2", next?.slug)
        assertEquals("first-2", next?.firstChapterCode)
        assertEquals(true, next?.isCompleted)
        assertEquals("Salt Mine", next?.seriesName)
    }

    @Test
    fun `a book nobody can start yet is passed over, and the next keeps its own number`() {
        assertEquals(3, nextBookAfter(seriesOf(book(1), book(2, firstChapter = null), book(3)), "book-1")?.number)
    }

    @Test
    fun `nothing comes after the last book, or after a book the series doesn't show`() {
        assertNull(nextBookAfter(seriesOf(book(1), book(2)), "book-2"))
        assertNull(nextBookAfter(seriesOf(book(1), book(2)), "book-9"))
    }
}
