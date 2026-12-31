/*
 * Puts a book's pieces on pages, one under another, and starts a new page when one is full
 * (S1-E16-32).
 * Who calls it: BookPdf.kt, once to count the pages and once to draw them.
 * What it calls next: the phone's PdfPaper.
 */
package tech.ghemotoc.ui.bookfile.pdf

/** An A5 page, in points, and its margin. */
internal const val PAGE_WIDTH = 419.53f
internal const val PAGE_HEIGHT = 595.28f
internal const val PAGE_MARGIN = 50f

/** The room for text: from side to side, and from the top margin to the bottom one. */
internal const val TEXT_WIDTH = PAGE_WIDTH - 2 * PAGE_MARGIN
private const val TEXT_BOTTOM = PAGE_HEIGHT - PAGE_MARGIN

/** Rounding never pushes a last line to the next page. */
private const val SPARE_ROOM = 0.5f

/** A piece whose lines are known. */
private sealed interface LaidPiece {
    val height: Float

    class Words(val piece: PdfPiece.Words, val lines: PdfLines, val aside: PdfLines?) : LaidPiece {
        override val height = piece.before + lines.topOf(lines.lineCount) + piece.after
    }

    class Rule(val piece: PdfPiece.Rule) : LaidPiece {
        override val height = 2 * piece.space
    }
}

/**
 * Fills pages.
 *
 * @param paper the phone's paper, or a [CountingPaper] when only the numbers are wanted.
 */
internal class PdfPageFiller(private val paper: PdfPaper) {
    /** How many pages there are, the open one included. */
    var pageCount = 0
        private set

    /** The links and the starts of the chapters found on the way. */
    val links = mutableListOf<PdfLink>()
    val chapterPlaces = mutableListOf<PdfPlace>()

    /** What stands at the foot of a page, from its number; null for none. */
    private var footer: (Int) -> PdfPiece.Words? = { null }

    /** How far down the open page is filled, and whether something stands on it. */
    private var top = PAGE_MARGIN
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
                if (!fits(height + piece.roomAfter) && height + piece.roomAfter <= TEXT_BOTTOM - PAGE_MARGIN) nextPage()
                laid.forEach(::place)
            }
            else -> place(laid(piece))
        }
    }

    /** Puts pieces at the foot of the open page, as printed books have their publisher's page. */
    fun placeAtFoot(pieces: List<PdfPiece>) {
        val laid = pieces.map(::laid)
        val height = laid.fold(0f) { sum, each -> sum + each.height }
        top = maxOf(PAGE_MARGIN, TEXT_BOTTOM - height)
        laid.forEach(::place)
    }

    private fun startPage() {
        paper.startPage()
        pageCount++
        top = PAGE_MARGIN
        isEmpty = true
    }

    private fun endPage() {
        if (pageCount == 0) return
        footer(pageCount)?.let { words ->
            val lines = paper.linesOf(words.text)
            paper.draw(lines, 0, lines.lineCount, PAGE_MARGIN + words.left, TEXT_BOTTOM + words.before)
        }
        paper.endPage()
    }

    private fun nextPage() {
        if (isEmpty) return
        endPage()
        startPage()
    }

    private fun fits(height: Float): Boolean = top + height <= TEXT_BOTTOM + SPARE_ROOM

    /** Breaks a piece into lines. A group inside a group doesn't exist. */
    private fun laid(piece: PdfPiece): LaidPiece = when (piece) {
        is PdfPiece.Words -> LaidPiece.Words(piece, paper.linesOf(piece.text), piece.aside?.let { paper.linesOf(it.text) })
        is PdfPiece.Rule -> LaidPiece.Rule(piece)
        is PdfPiece.Together -> error("A group can't hold a group.")
    }

    private fun place(laid: LaidPiece) = when (laid) {
        is LaidPiece.Words -> placeWords(laid)
        is LaidPiece.Rule -> placeRule(laid)
    }

    private fun placeRule(laid: LaidPiece.Rule) {
        if (!fits(laid.height)) nextPage()
        paper.drawRule(PAGE_MARGIN + laid.piece.left, top + laid.piece.space, laid.piece.width)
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
        val left = PAGE_MARGIN + piece.left
        paper.draw(laid.lines, from, until, left, top)
        if (from == 0) {
            if (laid.aside != null && piece.aside != null) {
                paper.draw(laid.aside, 0, laid.aside.lineCount, PAGE_MARGIN + piece.aside.left, top)
            }
            if (piece.startsChapter != null) chapterPlaces += placeOf(left, top, left + piece.text.width, top)
        }
        if (piece.opensChapter != null) {
            // The whole row opens the chapter, its page number too.
            val bottom = top + laid.lines.topOf(until) - laid.lines.topOf(from)
            links += PdfLink(placeOf(PAGE_MARGIN, top, PAGE_WIDTH - PAGE_MARGIN, bottom), chapter = piece.opensChapter)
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
    override fun endPage() = Unit
}
