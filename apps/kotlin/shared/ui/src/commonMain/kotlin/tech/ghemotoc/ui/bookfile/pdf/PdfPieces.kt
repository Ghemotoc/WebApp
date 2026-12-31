/*
 * Turns a chapter's text into the pieces of a PDF page (S1-E16-32; the website's
 * src/lib/book-file/pdf/pdfBlocks.ts).
 *
 * The look follows the reader and board B29c: the first paragraph starts at the edge and the ones
 * after it a little further in; a poem's or a play's long line wraps under itself.
 * Who calls it: PdfBookPages.kt.
 * What it calls next: nothing; PdfPageFiller.kt puts the pieces on pages.
 */
package tech.ghemotoc.ui.bookfile.pdf

import tech.ghemotoc.ui.bookfile.BookBlock
import tech.ghemotoc.ui.bookfile.BookPoemLine
import tech.ghemotoc.ui.bookfile.BookRun

/** One thing that stands on a page. */
sealed interface PdfPiece {
    /**
     * A paragraph.
     *
     * @property left how far from the left margin its room starts.
     * @property before the space above it, and [after] the space under it.
     * @property startsChapter set on a chapter's first line: its place in the list of chapters.
     * @property opensChapter set on a line of the contents.
     * @property aside a short text on the same line: the page number in the contents.
     */
    data class Words(
        val text: PdfText,
        val left: Float,
        val before: Float = 0f,
        val after: Float = 0f,
        val startsChapter: Int? = null,
        val opensChapter: Int? = null,
        val aside: Aside? = null,
    ) : PdfPiece

    /** A text beside a paragraph's first line. */
    data class Aside(val text: PdfText, val left: Float)

    /** The short fine line between two scenes. */
    data class Rule(val left: Float, val width: Float, val space: Float) : PdfPiece

    /**
     * Pieces that stay on one page when they fit on one.
     *
     * @property roomAfter how much must still fit under them, so a heading never ends a page.
     */
    data class Together(val pieces: List<PdfPiece>, val roomAfter: Float = 0f) : PdfPiece
}

/** The size of the story's text, and of its footnotes. */
internal const val BODY_SIZE = 11f
private const val NOTE_SIZE = 9f

/** The sizes of a heading inside a chapter, for its two levels. */
private const val LARGE_HEADING_SIZE = 14f
private const val SMALL_HEADING_SIZE = 12f
private const val LARGE_HEADING_LEVEL = 2

/** The first line of a paragraph after another one. */
private const val FIRST_LINE_INDENT = 14f

/** How far a long line of a poem or a speech wraps under itself, and one step of a poem's indent. */
internal const val HANGING_INDENT = 14f

/** A quotation stands in from both sides. */
private const val QUOTE_INSET = 20f

/** The room for a list's dot, and for its number. */
private const val DOT_INSET = 10f
private const val NUMBER_INSET = 18f

/** The space after a stanza, a list or a quotation, a line of a list, a speech and a footnote. */
private const val PIECE_GAP = 11f
private const val ITEM_GAP = 4f
private const val SPEECH_GAP = 6f
private const val NOTE_GAP = 3f

/** The space above and under a heading, and the text that must fit under it. */
private const val BEFORE_HEADING = 14f
private const val AFTER_HEADING = 8f
private const val ROOM_AFTER_HEADING = 36f

/** A stanza up to this many lines stays on one page. */
private const val LINES_KEPT_TOGETHER = 14

/** The line between two scenes: its width, and the space on both sides of it. */
private const val RULE_WIDTH = 80f
private const val RULE_SPACE = 15f

/** Where text may stand: from the left margin, and how wide. */
data class PdfRoom(val left: Float, val width: Float, val language: PdfLanguage) {
    /** The same room, smaller at the side where lines start, at the other side, or both. */
    internal fun inside(start: Float, end: Float = 0f): PdfRoom =
        copy(left = left + if (language.isRightToLeft) end else start, width = width - start - end)
}

/** A paragraph in the whole of a room. */
internal fun PdfRoom.words(runs: List<BookRun>, size: Float = BODY_SIZE, after: Float = 0f): PdfPiece.Words =
    PdfPiece.Words(PdfText(runs, language, size, width), left, after = after)

/** A paragraph whose long lines wrap under themselves, [indent] further in. */
internal fun PdfRoom.hanging(runs: List<BookRun>, indent: Float, after: Float, size: Float = BODY_SIZE): PdfPiece.Words =
    PdfPiece.Words(PdfText(runs, language, size, width, otherIndent = indent), left, after = after)

/** The same paragraph in the middle. */
internal fun PdfPiece.Words.centred(): PdfPiece.Words = copy(text = text.copy(align = PdfAlign.CENTRE))

/** A chapter's pieces, one under another. */
fun piecesOf(blocks: List<BookBlock>, room: PdfRoom): List<PdfPiece> = blocks.flatMapIndexed { index, block ->
    if (block is BookBlock.Paragraph) {
        listOf(paragraph(block, blocks.getOrNull(index - 1), blocks.getOrNull(index + 1), room))
    } else {
        piecesOf(block, room)
    }
}

/** Ordinary text, which looks at what stands before and after it. */
private fun paragraph(block: BookBlock.Paragraph, previous: BookBlock?, next: BookBlock?, room: PdfRoom): PdfPiece {
    val indent = if (previous is BookBlock.Paragraph) FIRST_LINE_INDENT else 0f
    // These bring their own space, and so does the end of the chapter.
    val needsNoGap = next == null || next is BookBlock.Paragraph || next is BookBlock.Heading || next is BookBlock.SceneBreak
    val words = room.words(block.runs, after = if (needsNoGap) 0f else PIECE_GAP)
    return words.copy(text = words.text.copy(firstIndent = indent))
}

/** Every other kind of block. */
private fun piecesOf(block: BookBlock, room: PdfRoom): List<PdfPiece> = when (block) {
    is BookBlock.Paragraph -> listOf(room.words(block.runs))
    is BookBlock.Heading -> listOf(heading(block, room))
    BookBlock.SceneBreak -> listOf(sceneBreak(room))
    is BookBlock.Quote -> withGapAfter(piecesOf(block.blocks, room.inside(QUOTE_INSET, QUOTE_INSET)))
    is BookBlock.ItemList -> withGapAfter(itemList(block, room))
    is BookBlock.Stanza -> stanza(block, room)
    is BookBlock.Speech -> {
        val name = BookRun("${block.name.uppercase()}  ", isBold = true)
        listOf(room.hanging(listOf(name) + block.runs, HANGING_INDENT, SPEECH_GAP))
    }
    is BookBlock.Direction -> listOf(direction(block, room))
    is BookBlock.Notes -> listOf(sceneBreak(room)) + block.notes.mapIndexed { index, note ->
        room.hanging(listOf(BookRun("${index + 1}. $note")), HANGING_INDENT, NOTE_GAP, NOTE_SIZE)
    }
}

/** A heading inside the chapter, with the start of its text. */
private fun heading(block: BookBlock.Heading, room: PdfRoom): PdfPiece {
    val size = if (block.level == LARGE_HEADING_LEVEL) LARGE_HEADING_SIZE else SMALL_HEADING_SIZE
    val words = room.words(block.runs.map { it.copy(isBold = true) }, size, AFTER_HEADING).copy(before = BEFORE_HEADING)
    return PdfPiece.Together(listOf(if (block.isCentred) words.centred() else words), ROOM_AFTER_HEADING)
}

private fun sceneBreak(room: PdfRoom): PdfPiece =
    PdfPiece.Rule(room.left + (room.width - RULE_WIDTH) / 2, RULE_WIDTH, RULE_SPACE)

/** A play's direction, in italics. */
private fun direction(block: BookBlock.Direction, room: PdfRoom): PdfPiece {
    val runs = block.runs.map { it.copy(isItalic = true) }
    return if (block.isCentred) {
        room.words(runs, after = SPEECH_GAP).centred()
    } else {
        room.inside(HANGING_INDENT).words(runs, after = SPEECH_GAP)
    }
}

/** A list: each item's first paragraph carries its dot or its number. */
private fun itemList(block: BookBlock.ItemList, room: PdfRoom): List<PdfPiece> {
    val inset = if (block.firstNumber == null) DOT_INSET else NUMBER_INSET
    return block.items.flatMapIndexed { index, item ->
        val mark = if (block.firstNumber == null) "• " else "${block.firstNumber + index}. "
        val first = item.firstOrNull()
        if (first is BookBlock.Paragraph) {
            val marked = room.hanging(listOf(BookRun(mark)) + first.runs, inset, ITEM_GAP)
            listOf(marked) + piecesOf(item.drop(1), room.inside(inset))
        } else {
            piecesOf(item, room.inside(inset))
        }
    }
}

/** A stanza: one line under another, a short stanza kept on one page. */
private fun stanza(block: BookBlock.Stanza, room: PdfRoom): List<PdfPiece> {
    val lines = block.lines.mapIndexed { index, line ->
        val after = if (index == block.lines.lastIndex) PIECE_GAP else 0f
        poemLine(line, block.isCentred, after, room)
    }
    return if (lines.size > LINES_KEPT_TOGETHER) lines else listOf(PdfPiece.Together(lines))
}

private fun poemLine(line: BookPoemLine, isCentred: Boolean, after: Float, room: PdfRoom): PdfPiece {
    // An empty line keeps its height.
    val runs = line.runs.ifEmpty { listOf(BookRun(" ")) }
    if (isCentred) return room.words(runs, after = after).centred()
    return room.inside(line.indentSteps * HANGING_INDENT).hanging(runs, HANGING_INDENT, after)
}

/** The pieces with more space under the last one. */
private fun withGapAfter(pieces: List<PdfPiece>): List<PdfPiece> {
    val last = pieces.lastOrNull() ?: return pieces
    val spaced = if (last is PdfPiece.Words) last.copy(after = maxOf(last.after, PIECE_GAP)) else last
    return pieces.dropLast(1) + spaced
}
