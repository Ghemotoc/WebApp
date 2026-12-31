/*
 * What a phone does for a book's PDF: it breaks text into lines and draws them (S1-E16-32).
 *
 * Each phone uses its own letters and its own rules for lines, so Arabic, Hindi, Thai and Chinese
 * come out as they do on its screens. Everything else about the pages is shared code.
 * Who calls it: BookPdf.kt and PdfPageFiller.kt.
 * What it calls next: PdfPaper.android.kt (StaticLayout and PdfDocument) or PdfPaper.ios.kt
 * (Core Text and Core Graphics).
 */
package tech.ghemotoc.ui.bookfile.pdf

import androidx.compose.ui.graphics.Color
import okio.ByteString
import tech.ghemotoc.ui.bookfile.BookRun

/** The size of a page and of its margin, in points. */
enum class PdfSheet(val width: Float, val height: Float, val margin: Float) {
    /** A book's page. */
    A5(width = 419.53f, height = 595.28f, margin = 50f),

    /** A page for a printer at home. */
    A4(width = 595.28f, height = 841.89f, margin = 72f),
    ;

    /** The room for text from side to side, and where it ends at the bottom. */
    internal val textWidth: Float get() = width - 2 * margin
    internal val textBottom: Float get() = height - margin
}

/** The side or the middle that lines stand at; [START] is the right side of a right-to-left text. */
enum class PdfAlign { START, CENTRE, END }

/** The language of some words and the way they run. */
data class PdfLanguage(val code: String, val isRightToLeft: Boolean)

/**
 * One paragraph and how it looks, in points.
 *
 * @property width the room for its lines.
 * @property firstIndent how much further in the first line starts, and [otherIndent] the others.
 */
data class PdfText(
    val runs: List<BookRun>,
    val language: PdfLanguage,
    val size: Float,
    val width: Float,
    val align: PdfAlign = PdfAlign.START,
    val firstIndent: Float = 0f,
    val otherIndent: Float = 0f,
    val color: Color = Color.Black,
)

/** Words of a paragraph that open an address: their line and where they start and end on it. */
data class PdfLinkedWords(val line: Int, val left: Float, val right: Float, val address: String)

/** A paragraph broken into lines. */
interface PdfLines {
    val lineCount: Int

    /** How far down line [line] starts; for [lineCount] it is the height of the paragraph. */
    fun topOf(line: Int): Float

    /** The links; asked only when the paragraph has one. */
    fun linkedWords(): List<PdfLinkedWords>
}

/** The three files of the book's own font. */
class PdfFonts(val regular: ByteArray, val semibold: ByteArray, val italic: ByteArray)

/** The pages of one file. Close it, also after a mistake, because it holds memory of the phone. */
interface PdfPaper : AutoCloseable {
    /** Breaks a paragraph into lines. */
    fun linesOf(text: PdfText): PdfLines

    /** Whether the phone has a letter, in any of its fonts. */
    fun hasLetter(letter: String): Boolean

    fun startPage()

    /** Draws some lines of a paragraph; the first of them has its top at [top]. */
    fun draw(lines: PdfLines, from: Int, until: Int, left: Float, top: Float)

    /** Draws a fine line from side to side. */
    fun drawRule(left: Float, top: Float, width: Float)

    /** Draws a picture; what the phone can't read as one leaves its place empty. */
    fun drawPicture(jpeg: ByteString, left: Float, top: Float, width: Float, height: Float)

    /** Fills a square. */
    fun drawSquare(left: Float, top: Float, side: Float, color: Color)

    fun endPage()

    /** The file, once every page has ended. */
    fun finish(): ByteArray
}

/** This phone's paper for pages of [sheet]'s size. */
internal expect fun newPdfPaper(fonts: PdfFonts, sheet: PdfSheet): PdfPaper

/** How far apart a book's lines stand, as a part of the font's own height (the website's pdfFonts.ts). */
internal const val PDF_LINE_HEIGHT = 1.15f

/** How large a footnote's raised number is beside its words, and how far up it stands. */
internal const val RAISED_NUMBER_SIZE = 0.58f
internal const val RAISED_NUMBER_LIFT = 0.35f

/** How thick a fine line is. */
internal const val PDF_RULE_THICKNESS = 0.7f
