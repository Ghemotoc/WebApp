/*
 * Ends the scrolling part of the word card in the middle of a line, so that a reader sees that it goes on
 * (S1-E4-18b; Sasha, 2 Jan 2027).
 * Who calls it: WordCard.kt, for the meanings of a word.
 * What it calls next: nothing. Each text tells where its lines stand, and the card asks for the last
 * one that still fits.
 */
package tech.ghemotoc.ui.words

import androidx.compose.runtime.Stable
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.layout
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.unit.Dp

/** Where the lines of text stand on the card's scrolling page. */
@Stable
internal class LinesOnCard {
    /** The middle of each line by its text, in pixels from the top of the page. */
    private val middles = mutableStateMapOf<String, List<Float>>()

    /** The whole page, also what is scrolled out of sight; the card sets it. */
    var page: LayoutCoordinates? = null

    /** Notes the lines of [text], which was measured as [measured] and stands at [place]. */
    fun note(text: String, measured: TextLayoutResult?, place: LayoutCoordinates) {
        val page = page?.takeIf { it.isAttached } ?: return
        if (measured == null) return
        val top = page.localPositionOf(place, Offset.Zero).y
        val found = List(measured.lineCount) { top + (measured.getLineTop(it) + measured.getLineBottom(it)) / 2 }
        // A scroll places the texts again at the same spot, which changes nothing.
        if (middles[text] != found) middles[text] = found
    }

    /** The middle of the last line that starts within [height], or [height] before any line is known. */
    fun lastMiddleWithin(height: Int): Int =
        middles.values.flatten().filter { it <= height }.maxOrNull()?.toInt() ?: height
}

/** At most [most] high. What is longer ends in the middle of a line. */
internal fun Modifier.endsInALine(lines: LinesOnCard, most: Dp): Modifier = layout { page, limits ->
    val room = minOf(limits.maxHeight, most.roundToPx())
    val isLonger = page.maxIntrinsicHeight(limits.maxWidth) > room
    val height = if (isLonger) lines.lastMiddleWithin(room) else room
    val placed = page.measure(limits.copy(minHeight = 0, maxHeight = height))
    layout(placed.width, placed.height) { placed.place(0, 0) }
}

/** Tells [lines] where this text stands. @param measured the text's own lines. */
internal fun Modifier.notedIn(lines: LinesOnCard, text: String, measured: () -> TextLayoutResult?): Modifier =
    onGloballyPositioned { lines.note(text, measured(), it) }
