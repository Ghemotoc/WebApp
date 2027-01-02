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

import androidx.compose.ui.graphics.Color
import okio.ByteString
import tech.ghemotoc.ui.bookfile.BookBlock
import tech.ghemotoc.ui.bookfile.BookPicture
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

    /** A picture of the writer's, with the space [after] it. */
    data class Picture(val jpeg: ByteString, val left: Float, val width: Float, val height: Float, val after: Float) : PdfPiece

    /**
     * A character's name beside a small picture.
     *
     * @property jpeg the picture, square, or null for the [initials] on a coloured square.
     * @property left where the picture starts, and [nameLeft] where the name does.
     */
    data class Face(
        val jpeg: ByteString?,
        val initials: PdfText,
        val left: Float,
        val name: PdfText,
        val nameLeft: Float,
        val before: Float,
        val after: Float,
    ) : PdfPiece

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

/** The name of a song's part: its size, and the space under it. */
private const val PART_NAME_SIZE = 10f
private const val PART_NAME_GAP = 2f

/** The space above and under a heading, and the text that must fit under it. */
private const val BEFORE_HEADING = 14f
private const val AFTER_HEADING = 8f
private const val ROOM_AFTER_HEADING = 36f

/** A stanza up to this many lines stays on one page. */
private const val LINES_KEPT_TOGETHER = 14

/** The line between two scenes: its width, and the space on both sides of it. */
private const val RULE_WIDTH = 80f
private const val RULE_SPACE = 15f

/** The side of a character's small picture, the space beside it, and the size of the initials on it. */
internal const val FACE_SIDE = 32f
private const val BESIDE_FACE = 8f
private const val INITIALS_SIZE = 12f

/** The space after a short line of its own ("Role: Lead"). */
private const val LINE_GAP = 4f

/** A picture never fills more than this part of a room's width in height, so the text beside it stays near. */
private const val TALLEST_PICTURE = 1.2f

/** Points for each pixel of a picture: a small one is not blown up. */
private const val POINTS_PER_PIXEL = 0.75f

/**
 * Where text may stand: from the left margin, and how wide.
 *
 * @property pictures the pictures that arrived, by their ID; only files of a writer's own work have any.
 */
data class PdfRoom(
    val left: Float,
    val width: Float,
    val language: PdfLanguage,
    val pictures: Map<String, BookPicture> = emptyMap(),
) {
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
    is BookBlock.Speech -> listOf(named(block.name.uppercase(), block.runs, room))
    // The word of a sound stands as the writer typed it, so nobody takes it for a speaker.
    is BookBlock.Sound -> listOf(named(block.word, block.runs, room))
    is BookBlock.ScriptLine -> listOf(scriptLine(block, room))
    is BookBlock.Direction -> listOf(direction(block, room))
    is BookBlock.Notes -> listOf(sceneBreak(room)) + block.notes.mapIndexed { index, note ->
        room.hanging(listOf(BookRun("${index + 1}. $note")), HANGING_INDENT, NOTE_GAP, NOTE_SIZE)
    }
    is BookBlock.Picture -> listOf(picture(block, room))
    is BookBlock.Line -> listOf(room.words(block.runs, after = LINE_GAP))
    is BookBlock.Face -> listOf(PdfPiece.Together(listOf(face(block, room)), ROOM_AFTER_HEADING))
}

/** A picture in the middle, as wide as it was sent or as the room; or the line that stands in for it. */
private fun picture(block: BookBlock.Picture, room: PdfRoom): PdfPiece {
    val picture = room.pictures[block.pictureId]
        ?: return room.words(listOf(BookRun(block.missingLine, isItalic = true)), after = PIECE_GAP).centred()
    val shape = picture.height.toFloat() / picture.width
    val width = minOf(picture.width * POINTS_PER_PIXEL, room.width, room.width * TALLEST_PICTURE / shape)
    return PdfPiece.Picture(picture.jpeg, room.left + (room.width - width) / 2, width, width * shape, PIECE_GAP)
}

/** A character's name beside their picture, at the side the language starts from. */
private fun face(block: BookBlock.Face, room: PdfRoom): PdfPiece {
    val names = room.inside(FACE_SIDE + BESIDE_FACE)
    val initials = PdfText(listOf(BookRun(block.initials, isBold = true)), room.language, INITIALS_SIZE, FACE_SIDE, PdfAlign.CENTRE)
    return PdfPiece.Face(
        jpeg = block.pictureId?.let(room.pictures::get)?.jpeg,
        initials = initials.copy(color = Color.White),
        left = if (room.language.isRightToLeft) room.left + room.width - FACE_SIDE else room.left,
        name = PdfText(listOf(BookRun(block.name, isBold = true)), room.language, LARGE_HEADING_SIZE, names.width),
        nameLeft = names.left,
        before = BEFORE_HEADING,
        after = AFTER_HEADING,
    )
}

/** A heading inside the chapter, with the start of its text. */
private fun heading(block: BookBlock.Heading, room: PdfRoom): PdfPiece {
    val size = if (block.level == LARGE_HEADING_LEVEL) LARGE_HEADING_SIZE else SMALL_HEADING_SIZE
    val words = room.words(block.runs.map { it.copy(isBold = true) }, size, AFTER_HEADING).copy(before = BEFORE_HEADING)
    return PdfPiece.Together(listOf(if (block.isCentred) words.centred() else words), ROOM_AFTER_HEADING)
}

private fun sceneBreak(room: PdfRoom): PdfPiece =
    PdfPiece.Rule(room.left + (room.width - RULE_WIDTH) / 2, RULE_WIDTH, RULE_SPACE)

/** A name or a word in bold, then what belongs to it. */
private fun named(name: String, runs: List<BookRun>, room: PdfRoom): PdfPiece =
    room.hanging(listOf(BookRun("$name  ", isBold = true)) + runs, HANGING_INDENT, SPEECH_GAP)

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
    val named = listOfNotNull(block.name?.let { songPartName(it, block.isCentred, room) }) + lines
    return if (lines.size > LINES_KEPT_TOGETHER) named else listOf(PdfPiece.Together(named))
}

/** "Chorus", small and bold above its lines. */
private fun songPartName(name: String, isCentred: Boolean, room: PdfRoom): PdfPiece {
    val words = room.words(listOf(BookRun(name, isBold = true)), PART_NAME_SIZE, PART_NAME_GAP)
    return if (isCentred) words.centred() else words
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
