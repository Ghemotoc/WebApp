/*
 * Draws the plan of a downloaded classic as a PDF (S1-E16-32; board B29c; the website's
 * src/lib/book-file/pdf/bookFileToPdf.ts): A5, Literata, the book's own script, page numbers and a
 * list of chapters.
 *
 * The page breaks differ from the website's, because each phone has its own letters. The order and
 * the words are the same, because both draw the same plan.
 * The file says when the text last changed on the site and never when it was downloaded, and it
 * carries no password, lock or mark (Vera, PRIVACY, and Laura, LEGAL, 27 Dec 2026).
 * Who calls it: ClassicBookMaker.
 * What it calls next: PdfPageFiller for the pages and finishPdf() for the links and the cover.
 */
package tech.ghemotoc.ui.bookfile.pdf

import androidx.compose.ui.graphics.Color
import tech.ghemotoc.core.rules.isRightToLeft
import tech.ghemotoc.ui.bookfile.BookPicture
import tech.ghemotoc.ui.bookfile.BookFilePlan
import tech.ghemotoc.ui.bookfile.BookPage

/** The finished PDF, or why this phone can't make one. */
sealed interface BookPdfResult {
    class Made(val bytes: ByteArray) : BookPdfResult

    data class NotPossible(val reason: NoPdfReason) : BookPdfResult
}

/**
 * Makes the PDF.
 *
 * @param cover the cover, which the file keeps as it is.
 * @param mutedColor the ink of small lines.
 * @param paper the phone's paper, which this function closes.
 * @param onPiece called before each piece of text; it may throw to stop a long book.
 * @throws okio.IOException when the phone writes a file of an unknown form.
 */
fun writeBookPdf(
    plan: BookFilePlan,
    cover: BookPicture,
    mutedColor: Color,
    paper: PdfPaper,
    onPiece: () -> Unit = {},
): BookPdfResult = paper.use {
    // Step 1: a letter this phone doesn't have, or too many letters.
    val reason = noPdfReasonFor(plan, paper::hasLetter)
    if (reason != null) return BookPdfResult.NotPossible(reason)
    val run = BookPdfRun(plan, mutedColor, onPiece)
    // Step 2: go through the book without drawing, because the contents need every chapter's page.
    val counted = PdfPageFiller(CountingPaper(paper), PdfSheet.A5)
    run.fill(counted) { 0 }
    val chapterPages = counted.chapterPlaces.map { it.page + 1 }
    // Step 3: the same again, drawn.
    val filled = PdfPageFiller(paper, PdfSheet.A5)
    run.fill(filled) { chapter -> chapterPages[chapter] }
    // Step 4: what no phone writes by itself.
    BookPdfResult.Made(finishPdf(paper.finish(), run.marksOf(filled, cover)))
}

/** One book's way through the pages. */
private class BookPdfRun(private val plan: BookFilePlan, mutedColor: Color, private val onPiece: () -> Unit) {
    private val pages = PdfBookPages(
        book = PdfLanguage(plan.languageCode, isRightToLeft(plan.languageCode)),
        words = PdfLanguage(plan.wordsLanguageCode, isRightToLeft(plan.wordsLanguageCode)),
        mutedColor = mutedColor,
    )

    /** Puts every page of the plan on paper, each on a new page of the file. */
    fun fill(filler: PdfPageFiller, pageOf: (Int) -> Int) {
        var chapter = 0
        for (page in plan.pages) {
            when (page) {
                // The cover's page stays empty: finishPdf() draws the picture as it is.
                is BookPage.Cover -> filler.startPart { null }
                is BookPage.Title -> {
                    filler.startPart { pages.titleFooter(page) }
                    filler.placeEach(pages.title(page))
                }
                is BookPage.Publisher -> {
                    filler.startPart { null }
                    filler.placeAtFoot(pages.publisher(page))
                }
                is BookPage.Contents -> {
                    filler.startPart(pages::pageNumber)
                    filler.placeEach(pages.contents(page, pageOf))
                }
                is BookPage.Chapter -> {
                    filler.startPart(pages::pageNumber)
                    filler.placeEach(pages.chapter(page, chapter++))
                }
                is BookPage.Last -> {
                    filler.startPart { null }
                    filler.placeEach(pages.last(page))
                }
            }
        }
        filler.end()
    }

    private fun PdfPageFiller.placeEach(pieces: List<PdfPiece>) {
        for (piece in pieces) {
            onPiece()
            place(piece)
        }
    }

    /** What finishPdf() adds to the drawn pages. */
    fun marksOf(filler: PdfPageFiller, cover: BookPicture): PdfMarks {
        val chapters = plan.pages.filterIsInstance<BookPage.Chapter>()
        return PdfMarks(
            about = PdfAbout(
                title = plan.title,
                author = plan.author,
                maker = plan.pages.filterIsInstance<BookPage.Title>().first().madeBy,
                languageCode = plan.languageCode,
                changedAt = plan.textChangedAt,
            ),
            cover = cover,
            links = filler.links,
            chapters = chapters.zip(filler.chapterPlaces) { chapter, place ->
                PdfChapterStart(chapter.heading.onOneLine, place.page, place.top)
            },
            pageWidth = PdfSheet.A5.width,
            pageHeight = PdfSheet.A5.height,
        )
    }
}
