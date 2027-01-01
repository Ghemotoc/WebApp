/*
 * Draws the pages around and between the chapters of a classic's PDF as pieces (S1-E16-32; board
 * B29c; the website's src/lib/book-file/pdf/pdfPages.ts): title page, publisher's page, contents
 * with page numbers, chapters, last page.
 * Who calls it: BookPdf.kt.
 * What it calls next: piecesOf() for a chapter's text.
 */
package tech.ghemotoc.ui.bookfile.pdf

import androidx.compose.ui.graphics.Color
import tech.ghemotoc.ui.bookfile.BookCast
import tech.ghemotoc.ui.bookfile.BookHeading
import tech.ghemotoc.ui.bookfile.BookPage
import tech.ghemotoc.ui.bookfile.BookRun

/** How far down a title page, a chapter and the last page start. */
private const val TITLE_PAGE_TOP = 110f
private const val CHAPTER_TOP = 40f
private const val LAST_PAGE_TOP = 170f

/** The sizes of the title, of a chapter's title, of the author, and of the small line above a title. */
private const val TITLE_SIZE = 24f
private const val CHAPTER_SIZE = 17f
private const val AUTHOR_SIZE = 13f
private const val PLACE_SIZE = 12f

/** The size of the publisher's page and of the page numbers. */
private const val SMALL_SIZE = 9f

/** The room for a page number in the contents. */
private const val PAGE_NUMBER_WIDTH = 44f

/** The spaces between the lines of these pages. */
private const val AFTER_TITLE = 14f
private const val BEFORE_CHAPTER_NAME = 26f
private const val BEFORE_TRANSLATOR = 12f
private const val UNDER_PLACE = 4f
private const val AFTER_PARAGRAPH = 7f
private const val AFTER_CONTENTS_HEADING = 16f
private const val AFTER_ENTRY = 4f
private const val AFTER_CHAPTER_HEADING = 24f
private const val AFTER_CAST_HEADING = 8f
private const val AFTER_CAST_MEMBER = 3f
private const val AFTER_CAST = 20f
private const val AFTER_LAST_LINE = 10f
private const val ABOVE_PAGE_NUMBER = 12f

/** Cover, title page and publisher's page have no number. */
private const val PAGES_WITHOUT_NUMBER = 3

/**
 * Draws the pages of one book.
 *
 * @param book the book's own language.
 * @param words the language of the words around it.
 * @param mutedColor the ink of the small line above a chapter's title.
 */
internal class PdfBookPages(private val book: PdfLanguage, words: PdfLanguage, private val mutedColor: Color) {
    private val bookRoom = PdfRoom(0f, PdfSheet.A5.textWidth, book)
    private val wordsRoom = PdfRoom(0f, PdfSheet.A5.textWidth, words)

    /** A heading in the reader's language stands at the side the book starts from. */
    private val headingRoom = PdfRoom(0f, PdfSheet.A5.textWidth, words.copy(isRightToLeft = book.isRightToLeft))

    fun title(page: BookPage.Title): List<PdfPiece> = buildList {
        val title = bookRoom.words(listOf(BookRun(page.title, isBold = true)), TITLE_SIZE, AFTER_TITLE)
        add(title.centred().copy(before = TITLE_PAGE_TOP))
        add(bookRoom.words(listOf(BookRun(page.author)), AUTHOR_SIZE).centred())
        page.chapter?.let { addAll(heading(it, BEFORE_CHAPTER_NAME, startsChapter = null)) }
        page.translatorLine?.let { line ->
            add(wordsRoom.words(listOf(BookRun(line, isItalic = true))).centred().copy(before = BEFORE_TRANSLATOR))
        }
    }

    /** The product's name at the foot of the title page. */
    fun titleFooter(page: BookPage.Title): PdfPiece.Words =
        wordsRoom.words(listOf(BookRun(page.madeBy, isBold = true)), AUTHOR_SIZE).centred()

    fun publisher(page: BookPage.Publisher): List<PdfPiece> =
        page.paragraphs.map { wordsRoom.words(it, SMALL_SIZE, AFTER_PARAGRAPH) }

    /**
     * The contents: each chapter with its page number, the whole row a link to the chapter.
     *
     * @param pageOf the page of each chapter, counted from 1.
     */
    fun contents(page: BookPage.Contents, pageOf: (Int) -> Int): List<PdfPiece> {
        val heading = headingRoom.words(listOf(BookRun(page.heading, isBold = true)), CHAPTER_SIZE, AFTER_CONTENTS_HEADING)
        val names = bookRoom.inside(start = 0f, end = PAGE_NUMBER_WIDTH)
        val numbersLeft = if (book.isRightToLeft) 0f else PdfSheet.A5.textWidth - PAGE_NUMBER_WIDTH
        return listOf(heading.copy(before = CHAPTER_TOP)) + page.entries.mapIndexed { index, entry ->
            val number = PdfText(
                runs = listOf(BookRun(pageOf(index).toString())),
                // A number always runs from left to right.
                language = book.copy(isRightToLeft = false),
                size = BODY_SIZE,
                width = PAGE_NUMBER_WIDTH,
                align = if (book.isRightToLeft) PdfAlign.START else PdfAlign.END,
            )
            names.words(listOf(BookRun(entry.onOneLine)), after = AFTER_ENTRY)
                .copy(opensChapter = index, aside = PdfPiece.Aside(number, numbersLeft))
        }
    }

    /** One chapter; [index] is its place among the chapters. */
    fun chapter(page: BookPage.Chapter, index: Int): List<PdfPiece> {
        val heading = heading(page.heading, CHAPTER_TOP, startsChapter = index)
        val last = heading.last().copy(after = AFTER_CHAPTER_HEADING)
        return heading.dropLast(1) + last + page.cast?.let(::cast).orEmpty() + piecesOf(page.blocks, bookRoom)
    }

    fun last(page: BookPage.Last): List<PdfPiece> = listOf(
        wordsRoom.words(listOf(BookRun(page.line)), AUTHOR_SIZE, AFTER_LAST_LINE).centred().copy(before = LAST_PAGE_TOP),
        wordsRoom.words(listOf(BookRun(page.linkText, link = page.linkUrl))).centred(),
    )

    /** The number at the foot of a page; the first three have none. */
    fun pageNumber(number: Int): PdfPiece.Words? {
        if (number <= PAGES_WITHOUT_NUMBER) return null
        return wordsRoom.words(listOf(BookRun(number.toString())), SMALL_SIZE).centred().copy(before = ABOVE_PAGE_NUMBER)
    }

    /** A heading's lines in the middle: the place small above the title, or the place alone. */
    private fun heading(heading: BookHeading, before: Float, startsChapter: Int?): List<PdfPiece.Words> {
        val title = heading.title
        if (title == null) {
            val place = wordsRoom.words(listOf(BookRun(heading.place, isBold = true)), CHAPTER_SIZE)
            return listOf(place.centred().copy(before = before, startsChapter = startsChapter))
        }
        val place = wordsRoom.words(listOf(BookRun(heading.place)), PLACE_SIZE, UNDER_PLACE).centred()
        return listOf(
            place.copy(text = place.text.copy(color = mutedColor), before = before, startsChapter = startsChapter),
            bookRoom.words(listOf(BookRun(title, isBold = true)), CHAPTER_SIZE).centred(),
        )
    }

    /** A play's characters, before its first chapter. */
    private fun cast(cast: BookCast): List<PdfPiece> {
        val heading = headingRoom.words(listOf(BookRun(cast.heading, isBold = true)), PLACE_SIZE, AFTER_CAST_HEADING)
        return listOf(heading) + cast.members.mapIndexed { index, member ->
            val name = BookRun(member.name, isBold = true)
            val note = if (member.note.isEmpty()) emptyList() else listOf(BookRun("  ${member.note}"))
            val after = if (index == cast.members.lastIndex) AFTER_CAST else AFTER_CAST_MEMBER
            bookRoom.hanging(listOf(name) + note, HANGING_INDENT, after)
        }
    }
}
