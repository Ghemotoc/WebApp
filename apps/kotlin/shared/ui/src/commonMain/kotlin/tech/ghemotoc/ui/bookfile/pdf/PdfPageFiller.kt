/*
 * Puts a book's pieces on pages, one under another, and starts a new page when one is full
 * (S1-E16-32).
 * Who calls it: BookPdf.kt, once to count the pages and once to draw them.
 * What it calls next: the phone's PdfPaper.
 */
package tech.ghemotoc.ui.bookfile.pdf

import androidx.compose.ui.graphics.Color
import okio.ByteString
import tech.ghemotoc.ui.theme.GhemotocLightColors

/** Rounding never pushes a last line to the next page. */
private const val SPARE_ROOM = 0.5f

/** The colour behind a character's initials, as on the character's page in the app. */
private val faceColor = GhemotocLightColors.heading

/** A piece whose lines are known. */
private sealed interface LaidPiece {
    val height: Float

    class Words(val piece: PdfPiece.Words, val lines: PdfLines, val aside: PdfLines?) : LaidPiece {
        override val height = piece.before + lines.topOf(lines.lineCount) + piece.after
    }

    class Rule(val piece: PdfPiece.Rule) : LaidPiece {
        override val height = 2 * piece.space
    }

    class Picture(val piece: PdfPiece.Picture) : LaidPiece {
        override val height = piece.height + piece.after
    }

    class Face(val piece: PdfPiece.Face, val name: PdfLines, val initials: PdfLines) : LaidPiece {
        override val height = piece.before + maxOf(FACE_SIDE, name.topOf(name.lineCount)) + piece.after
    }
}

/**
 * Fills pages.
 *
 * @param paper the phone's paper, or a [CountingPaper] when only the numbers are wanted.
 * @param sheet the size of the paper's pages.
 */
internal class PdfPageFiller(private val paper: PdfPaper, private val sheet: PdfSheet) {
    /** How many pages there are, the open one included. */
    var pageCount = 0
        private set

    /** The links and the starts of the chapters found on the way. */
    val links = mutableListOf<PdfLink>()
    val chapterPlaces = mutableListOf<PdfPlace>()

    /** What stands at the foot of a page, from its number; null for none. */
    private var footer: (Int) -> PdfPiece.Words? = { null }

    /** How far down the open page is filled, and whether something stands on it. */
    private var top = sheet.margin
    private var isEmpty = true

    /** Starts a new page for a new part of the book. */
    fun startPart(footer: (Int) -> PdfPiece.Words?) {
        endPage()
        this.footer = footer
        startPage()
    }

    /** Ends the last page. */
    fun end() = endPage()

    /** Puts a piece under the last one. */
    fun place(piece: PdfPiece) {
        when (piece) {
            is PdfPiece.Together -> {
                val laid = piece.pieces.map(::laid)
                val height = laid.fold(0f) { sum, each -> sum + each.height }
                // A group taller than a page is broken like any other text.
                if (!fits(height + piece.roomAfter) && height + piece.roomAfter <= sheet.textBottom - sheet.margin) nextPage()
                laid.forEach(::place)
            }
            else -> place(laid(piece))
        }
    }

    /** Puts pieces at the foot of the open page, as printed books have their publisher's page. */
    fun placeAtFoot(pieces: List<PdfPiece>) {
        val laid = pieces.map(::laid)
        val height = laid.fold(0f) { sum, each -> sum + each.height }
        top = maxOf(sheet.margin, sheet.textBottom - height)
        laid.forEach(::place)
    }

    private fun startPage() {
        paper.startPage()
        pageCount++
        top = sheet.margin
        isEmpty = true
    }

    private fun endPage() {
        if (pageCount == 0) return
        footer(pageCount)?.let { words ->
            val lines = paper.linesOf(words.text)
            paper.draw(lines, 0, lines.lineCount, sheet.margin + words.left, sheet.textBottom + words.before)
        }
        paper.endPage()
    }

    private fun nextPage() {
        if (isEmpty) return
        endPage()
        startPage()
    }

    private fun fits(height: Float): Boolean = top + height <= sheet.textBottom + SPARE_ROOM

    /** Breaks a piece into lines. A group inside a group doesn't exist. */
    private fun laid(piece: PdfPiece): LaidPiece = when (piece) {
        is PdfPiece.Words -> LaidPiece.Words(piece, paper.linesOf(piece.text), piece.aside?.let { paper.linesOf(it.text) })
        is PdfPiece.Rule -> LaidPiece.Rule(piece)
        is PdfPiece.Picture -> LaidPiece.Picture(piece)
        is PdfPiece.Face -> LaidPiece.Face(piece, paper.linesOf(piece.name), paper.linesOf(piece.initials))
        is PdfPiece.Together -> error("A group can't hold a group.")
    }

    private fun place(laid: LaidPiece) = when (laid) {
        is LaidPiece.Words -> placeWords(laid)
        is LaidPiece.Rule -> placeRule(laid)
        is LaidPiece.Picture -> placeWhole(laid.height) { drawPicture(laid.piece) }
        is LaidPiece.Face -> placeWhole(laid.height) { drawFace(laid) }
    }

    /** Something that is never broken between two pages. */
    private fun placeWhole(height: Float, draw: () -> Unit) {
        if (!fits(height)) nextPage()
        draw()
        top += height
        isEmpty = false
    }

    private fun drawPicture(piece: PdfPiece.Picture) =
        paper.drawPicture(piece.jpeg, sheet.margin + piece.left, top, piece.width, piece.height)

    /** The picture or the initials, and the name beside its middle. */
    private fun drawFace(laid: LaidPiece.Face) {
        val piece = laid.piece
        val left = sheet.margin + piece.left
        val faceTop = top + piece.before
        if (piece.jpeg != null) {
            paper.drawPicture(piece.jpeg, left, faceTop, FACE_SIDE, FACE_SIDE)
        } else {
            paper.drawSquare(left, faceTop, FACE_SIDE, faceColor)
            drawBesideMiddle(laid.initials, left, faceTop)
        }
        drawBesideMiddle(laid.name, sheet.margin + piece.nameLeft, faceTop)
    }

    private fun drawBesideMiddle(lines: PdfLines, left: Float, faceTop: Float) {
        val room = maxOf(0f, FACE_SIDE - lines.topOf(lines.lineCount))
        paper.draw(lines, 0, lines.lineCount, left, faceTop + room / 2)
    }

    private fun placeRule(laid: LaidPiece.Rule) {
        if (!fits(laid.height)) nextPage()
        paper.drawRule(sheet.margin + laid.piece.left, top + laid.piece.space, laid.piece.width)
        top += laid.height
        isEmpty = false
    }

    private fun placeWords(laid: LaidPiece.Words) {
        val lines = laid.lines
        top += laid.piece.before
        var from = 0
        while (from < lines.lineCount) {
            // At least one line stands on a page, or a line taller than a page would never end.
            var until = from
            while (until < lines.lineCount && fits(lines.topOf(until + 1) - lines.topOf(from))) until++
            if (until == from && !isEmpty) {
                nextPage()
                continue
            }
            until = maxOf(until, from + 1)
            drawWords(laid, from, until)
            top += lines.topOf(until) - lines.topOf(from)
            isEmpty = false
            from = until
        }
        top += laid.piece.after
    }

    /** Draws some lines of a paragraph and notes what can be pressed there. */
    private fun drawWords(laid: LaidPiece.Words, from: Int, until: Int) {
        val piece = laid.piece
        val left = sheet.margin + piece.left
        paper.draw(laid.lines, from, until, left, top)
        if (from == 0) {
            if (laid.aside != null && piece.aside != null) {
                paper.draw(laid.aside, 0, laid.aside.lineCount, sheet.margin + piece.aside.left, top)
            }
            if (piece.startsChapter != null) chapterPlaces += placeOf(left, top, left + piece.text.width, top)
        }
        if (piece.opensChapter != null) {
            // The whole row opens the chapter, its page number too.
            val bottom = top + laid.lines.topOf(until) - laid.lines.topOf(from)
            links += PdfLink(placeOf(sheet.margin, top, sheet.width - sheet.margin, bottom), chapter = piece.opensChapter)
        }
        if (piece.text.runs.any { it.link != null }) noteAddresses(laid.lines, from, until, left)
    }

    private fun noteAddresses(lines: PdfLines, from: Int, until: Int, left: Float) {
        val start = top - lines.topOf(from)
        lines.linkedWords().filter { it.line in from..<until }.forEach { words ->
            val place = placeOf(left + words.left, start + lines.topOf(words.line), left + words.right, start + lines.topOf(words.line + 1))
            links += PdfLink(place, address = words.address)
        }
    }

    private fun placeOf(left: Float, top: Float, right: Float, bottom: Float) = PdfPlace(pageCount - 1, left, top, right, bottom)
}

/** Paper that breaks lines like the real one and draws nothing. */
internal class CountingPaper(private val real: PdfPaper) : PdfPaper by real {
    override fun startPage() = Unit
    override fun draw(lines: PdfLines, from: Int, until: Int, left: Float, top: Float) = Unit
    override fun drawRule(left: Float, top: Float, width: Float) = Unit
    override fun drawPicture(jpeg: ByteString, left: Float, top: Float, width: Float, height: Float) = Unit
    override fun drawSquare(left: Float, top: Float, side: Float, color: Color) = Unit
    override fun endPage() = Unit
}
