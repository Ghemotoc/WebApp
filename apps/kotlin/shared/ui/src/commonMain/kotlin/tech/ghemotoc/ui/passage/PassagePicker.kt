/*
 * Finds the word under a finger in one paragraph, and where selected words stand (S1-E16-36; board
 * B12).
 * Who calls it: RunsText tells it where each text stands; PassageChoice asks it for words, and
 * PassageBar and the two dots for places.
 * What it calls next: PassageWords for the characters. Every place is counted from the app's corner,
 * so that the page's own corner doesn't matter.
 */
package tech.ghemotoc.ui.passage

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.positionInRoot
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.LinkAnnotation
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.style.ResolvedTextDirection
import tech.ghemotoc.ui.reader.FOOTNOTE_TAG
import tech.ghemotoc.ui.reader.TextPlace

/**
 * One paragraph, stanza or speech.
 *
 * @property plain its text without its footnotes; a poem keeps its line breaks.
 */
class PassagePicker(val plain: String) {
    /** A text on the screen: the paragraph, or one line of a poem. */
    private class Piece {
        var layout: TextLayoutResult? = null
        var place: LayoutCoordinates? = null
        var shown = ShownText("")
        var start = 0

        /** What it is drawn from, once it is measured, placed and still on the page. */
        val drawn: Drawn? get() {
            val onPage = place?.takeIf { it.isAttached } ?: return null
            return layout?.let { Drawn(it, onPage.positionInRoot(), shown, start) }
        }
    }

    /** A piece on the page, [corner] being its place. */
    private class Drawn(val layout: TextLayoutResult, val corner: Offset, val shown: ShownText, val start: Int) {
        val end: Int = start + shown.words.length

        /** The box around the character at [offset] of the paragraph. */
        fun boxAt(offset: Int): Rect = layout.getBoundingBox(shown.toShown(offset - start)).translate(corner)

        fun isLeftToRight(offset: Int): Boolean =
            layout.getBidiRunDirection(shown.toShown(offset - start)) == ResolvedTextDirection.Ltr
    }

    private val pieces = mutableMapOf<Int, Piece>()

    /** Grows when a text moves or is measured again, so that what stands beside the words follows. */
    private var moves by mutableIntStateOf(0)

    /**
     * What the text on [line] needs: it says where it stands and draws the color behind [selected].
     *
     * @param color of the selected words.
     */
    fun placeOf(line: Int, color: Color, selected: () -> WordSpan?): TextPlace {
        val piece = pieces.getOrPut(line, ::Piece)
        val modifier = Modifier
            .onGloballyPositioned {
                piece.place = it
                moves++
            }
            .drawBehind {
                val layout = piece.layout
                val span = selected()
                if (layout != null && span != null) piece.shownSpan(span)?.let { drawPath(layout.getPathForRange(it.start, it.end), color) }
            }
        return TextPlace(modifier) { layout ->
            piece.layout = layout
            piece.shown = ShownText(layout.layoutInput.text.text, footnoteMarks(layout.layoutInput.text))
            findStarts()
            moves++
        }
    }

    /** The part of [span] that is in this piece, as shown; null when there is none. */
    private fun Piece.shownSpan(span: WordSpan): WordSpan? {
        val from = maxOf(span.start, start) - start
        val to = minOf(span.end, start + shown.words.length) - start
        // The end is after the last character, not before the footnote's number that follows it.
        return if (from >= to) null else WordSpan(shown.toShown(from), shown.toShown(to - 1) + 1)
    }

    /** A poem's lines may say the same words, so each is looked for after the one above it. */
    private fun findStarts() {
        val inOrder = pieces.entries.sortedBy { it.key }.map { it.value }
        startsIn(plain, inOrder.map { it.shown }).forEachIndexed { index, start ->
            // Words that aren't the writer's hold nothing to select.
            if (start == null) inOrder[index].shown = ShownText("") else inOrder[index].start = start
        }
    }

    private fun drawn(): List<Drawn> = pieces.entries.sortedBy { it.key }.mapNotNull { it.value.drawn }

    /** The character of the paragraph nearest to the [finger], or null while it isn't on the page. */
    fun characterAt(finger: Offset): Int? {
        val nearest = drawn().filter { it.shown.words.isNotEmpty() }.minByOrNull { it.distanceTo(finger.y) } ?: return null
        val shown = nearest.layout.getOffsetForPosition(finger - nearest.corner)
        return nearest.start + nearest.shown.toWords(shown).coerceAtMost(nearest.shown.words.length - 1)
    }

    /** How far above or under the piece [y] is; 0 on it. */
    private fun Drawn.distanceTo(y: Float): Float = maxOf(corner.y - y, y - corner.y - layout.size.height, 0f)

    /** The word nearest to the [finger], without the spaces and signs around it. */
    fun wordAt(finger: Offset): WordSpan? {
        val character = characterAt(finger) ?: return null
        // Between two words, the word before the space is meant.
        val inWord = (character downTo 0).firstOrNull { plain[it].isLetterOrDigit() }
            ?: plain.indices.firstOrNull { plain[it].isLetterOrDigit() }
            ?: return null
        val piece = drawn().firstOrNull { inWord in it.start until it.end } ?: return null
        val word = piece.layout.getWordBoundary(piece.shown.toShown(inWord - piece.start))
        return WordSpan(piece.start + piece.shown.toWords(word.start), piece.start + piece.shown.toWords(word.end))
    }

    /** Where the [selected] words stand, or null while they are off the page. */
    fun placeOf(selected: WordSpan): PassagePlace? {
        // Reading the number is what makes the bar and the dots follow the next move.
        if (moves == 0) return null
        val first = drawn().firstOrNull { selected.start in it.start until it.end } ?: return null
        val last = drawn().firstOrNull { selected.end - 1 in it.start until it.end } ?: return null
        val firstBox = first.boxAt(selected.start)
        val lastBox = last.boxAt(selected.end - 1)
        return PassagePlace(
            start = if (first.isLeftToRight(selected.start)) firstBox.bottomLeft else firstBox.bottomRight,
            end = if (last.isLeftToRight(selected.end - 1)) lastBox.bottomRight else lastBox.bottomLeft,
            box = Rect(
                minOf(firstBox.left, lastBox.left),
                minOf(firstBox.top, lastBox.top),
                maxOf(firstBox.right, lastBox.right),
                maxOf(firstBox.bottom, lastBox.bottom),
            ),
            lineHeight = firstBox.height,
        )
    }
}

/**
 * Where selected words stand.
 *
 * @property start under their first character, where the first dot goes.
 * @property end under their last one.
 * @property box from the first line to the last.
 */
class PassagePlace(val start: Offset, val end: Offset, val box: Rect, val lineHeight: Float)

/** Where the footnotes' numbers stand in [text]. */
private fun footnoteMarks(text: AnnotatedString): List<WordSpan> =
    text.getLinkAnnotations(0, text.length)
        .filter { (it.item as? LinkAnnotation.Clickable)?.tag?.startsWith(FOOTNOTE_TAG) == true }
        .map { WordSpan(it.start, it.end) }
