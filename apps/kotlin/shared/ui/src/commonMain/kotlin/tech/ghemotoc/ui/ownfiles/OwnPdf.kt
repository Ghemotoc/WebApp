/*
 * Draws an OwnFile as a PDF (S1-E16-41; the website's src/features/data-export/lib/storyToPdf.ts):
 * A4, page numbers, and a list of the parts beside the pages.
 * Who calls it: OwnFileWriter.kt.
 * What it calls next: the pieces, pages and paper of ui/bookfile/pdf, as a classic's PDF.
 */
package tech.ghemotoc.ui.ownfiles

import androidx.compose.ui.graphics.Color
import tech.ghemotoc.core.rules.isRightToLeft
import tech.ghemotoc.ui.bookfile.BookPicture
import tech.ghemotoc.ui.bookfile.BookRun
import tech.ghemotoc.ui.bookfile.pdf.BookPdfResult
import tech.ghemotoc.ui.bookfile.pdf.PdfAbout
import tech.ghemotoc.ui.bookfile.pdf.PdfChapterStart
import tech.ghemotoc.ui.bookfile.pdf.PdfLanguage
import tech.ghemotoc.ui.bookfile.pdf.PdfMarks
import tech.ghemotoc.ui.bookfile.pdf.PdfPageFiller
import tech.ghemotoc.ui.bookfile.pdf.PdfPaper
import tech.ghemotoc.ui.bookfile.pdf.PdfPiece
import tech.ghemotoc.ui.bookfile.pdf.PdfRoom
import tech.ghemotoc.ui.bookfile.pdf.PdfSheet
import tech.ghemotoc.ui.bookfile.pdf.centred
import tech.ghemotoc.ui.bookfile.pdf.finishPdf
import tech.ghemotoc.ui.bookfile.pdf.noPdfReasonFor
import tech.ghemotoc.ui.bookfile.pdf.piecesOf
import tech.ghemotoc.ui.bookfile.pdf.words
import tech.ghemotoc.ui.bookfile.pdf.wordsOf

/** The sizes of the title, of a part's heading and of the page numbers. */
private const val TITLE_SIZE = 24f
private const val HEADING_SIZE = 17f
private const val SMALL_SIZE = 9f

/** The spaces between the lines around the text. */
private const val AFTER_TITLE = 6f
private const val AFTER_BY_LINE = 14f
private const val AFTER_HEADING = 6f
private const val AFTER_FACTS = 14f
private const val ABOVE_PAGE_NUMBER = 18f

/**
 * Makes the PDF.
 *
 * @param pictures the pictures that arrived, by their ID.
 * @param maker the product's name, for the file's properties.
 * @param mutedColor the ink of small lines.
 * @param paper the phone's paper in A4, which this function closes.
 * @param onPiece called before each piece of text; it may throw to stop a long file.
 * @throws okio.IOException when the phone writes a file of an unknown form.
 */
internal fun writeOwnPdf(
    file: OwnFile,
    pictures: Map<String, BookPicture>,
    maker: String,
    mutedColor: Color,
    paper: PdfPaper,
    onPiece: () -> Unit = {},
): BookPdfResult = paper.use {
    // Step 1: a letter this phone doesn't have, or too many letters.
    noPdfReasonFor(wordsOf(file), paper::hasLetter)?.let { return BookPdfResult.NotPossible(it) }
    // Step 2: every page. No page names another one, so once is enough.
    val pages = OwnPdfPages(file, pictures, mutedColor)
    val filler = PdfPageFiller(paper, PdfSheet.A4)
    for (pieces in pages.each()) {
        filler.startPart(pages::pageNumber)
        for (piece in pieces) {
            onPiece()
            filler.place(piece)
        }
    }
    filler.end()
    // Step 3: what no phone writes by itself.
    val marks = PdfMarks(
        about = PdfAbout(file.title, file.writerName, maker, file.languageCode, file.changedAt),
        cover = null,
        links = filler.links,
        chapters = file.parts.zip(filler.chapterPlaces) { part, place -> PdfChapterStart(part.heading, place.page, place.top) },
        pageWidth = PdfSheet.A4.width,
        pageHeight = PdfSheet.A4.height,
    )
    BookPdfResult.Made(finishPdf(paper.finish(), marks))
}

/** Every text of the file, to look for letters the phone doesn't have. */
private fun wordsOf(file: OwnFile): Sequence<String> = sequence {
    yield(file.title + file.byLine + file.note.orEmpty())
    file.details.forEach { yield(it.label + it.value) }
    for (part in file.parts) {
        yield(part.heading + part.facts.orEmpty())
        yieldAll(part.blocks.asSequence().flatMap(::wordsOf))
    }
}

/** The pages of one file as pieces. */
private class OwnPdfPages(private val file: OwnFile, pictures: Map<String, BookPicture>, private val mutedColor: Color) {
    private val language = PdfLanguage(file.languageCode, isRightToLeft(file.languageCode))
    private val room = PdfRoom(0f, PdfSheet.A4.textWidth, language, pictures)

    /** The opening, then each part; each starts on a new page. */
    fun each(): Sequence<List<PdfPiece>> = sequence {
        yield(opening())
        file.parts.forEachIndexed { index, part -> yield(piecesOf(part, index)) }
    }

    private fun opening(): List<PdfPiece> = buildList {
        add(room.words(listOf(BookRun(file.title, isBold = true)), TITLE_SIZE, AFTER_TITLE))
        add(room.words(listOf(BookRun(file.byLine, isItalic = true)), after = AFTER_BY_LINE))
        addAll(piecesOf(file.details.map { it.asLine }, room))
        if (file.parts.isEmpty() && file.note != null) add(room.words(listOf(BookRun(file.note))))
    }

    private fun piecesOf(part: OwnPart, index: Int): List<PdfPiece> = buildList {
        val heading = room.words(listOf(BookRun(part.heading, isBold = true)), HEADING_SIZE, AFTER_HEADING)
        add(heading.copy(startsChapter = index))
        if (part.facts != null) {
            val facts = room.words(listOf(BookRun(part.facts, isItalic = true)), SMALL_SIZE, AFTER_FACTS)
            add(facts.copy(text = facts.text.copy(color = mutedColor)))
        }
        addAll(piecesOf(part.blocks, room))
    }

    fun pageNumber(number: Int): PdfPiece.Words =
        room.words(listOf(BookRun(number.toString())), SMALL_SIZE).centred().copy(before = ABOVE_PAGE_NUMBER)
}
