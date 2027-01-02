/*
 * Puts a film script's lines where a screenplay has them, in a PDF (S1-E16-93; the website's
 * src/lib/pdf/layoutsToPdf.ts, with the same measures).
 * Who calls it: PdfPieces.kt.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.bookfile.pdf

import tech.ghemotoc.core.rules.ScriptKind
import tech.ghemotoc.ui.bookfile.BookBlock
import tech.ghemotoc.ui.bookfile.isInCapitals
import tech.ghemotoc.ui.reader.inCapitals

/** The space above a scene, and above a line that doesn't follow its speaker. */
private const val ABOVE_SCENE = 24f
private const val ABOVE_LINE = 12f

/** The text that must fit under a scene or a name, so neither ends a page. */
private const val ROOM_UNDER_NAME = 36f

/** How far in a line starts and ends, in points, where the text is as wide as on an A4 page. */
private fun marginsOf(kind: ScriptKind): Pair<Float, Float> = when (kind) {
    ScriptKind.CHARACTER -> 158f to 0f
    ScriptKind.BRACKET -> 115f to 137f
    ScriptKind.DIALOGUE -> 72f to 108f
    ScriptKind.SCENE, ScriptKind.ACTION, ScriptKind.TRANSITION -> 0f to 0f
}

private fun spaceAbove(kind: ScriptKind): Float = when (kind) {
    ScriptKind.SCENE -> ABOVE_SCENE
    ScriptKind.BRACKET, ScriptKind.DIALOGUE -> 0f
    ScriptKind.ACTION, ScriptKind.CHARACTER, ScriptKind.TRANSITION -> ABOVE_LINE
}

/** One line of a script; names, scenes and transitions in capitals. */
internal fun scriptLine(block: BookBlock.ScriptLine, room: PdfRoom): PdfPiece {
    // Step 1: its margins, smaller in a smaller room.
    val scale = room.width / PdfSheet.A4.textWidth
    val (start, end) = marginsOf(block.kind)
    val runs = if (block.kind.isInCapitals) {
        block.runs.map { it.copy(text = inCapitals(it.text, room.language.code)) }
    } else {
        block.runs
    }
    val words = room.inside(start * scale, end * scale).words(runs).copy(before = spaceAbove(block.kind))
    // Step 2: a transition stands at the far side; a scene and a name stay with what follows them.
    return when (block.kind) {
        ScriptKind.TRANSITION -> words.copy(text = words.text.copy(align = PdfAlign.END))
        ScriptKind.SCENE, ScriptKind.CHARACTER -> PdfPiece.Together(listOf(words), ROOM_UNDER_NAME)
        else -> words
    }
}
