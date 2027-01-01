/*
 * What the poem's buttons do to its lines (S1-E16-43; the website's
 * src/features/writing/lib/poemCommands.ts, board D15).
 * Who calls it: ChapterEditorState.
 * What it calls next: EditorText.
 */
package tech.ghemotoc.ui.write

import androidx.compose.ui.text.TextRange

/** Spaces in one step, and the most steps a line takes. */
private const val SPACES_IN_A_STEP = 4
private const val MOST_STEPS = 4

/** The space that starts a line and isn't dropped when the poem is stored. */
private const val INDENT_SPACE = "\u00A0"

/** Moves every line from [start] to [end] one step in, or one step back. */
internal fun withIndent(old: EditorText, start: Int, end: Int, isFurtherIn: Boolean): Typed {
    val edits = mutableListOf<TextEdit>()
    var place = start
    while (place <= end) {
        val line = lineAt(old.text, place)
        edits.add(indented(old.text, line, isFurtherIn))
        place = line.last + 1
    }
    val (text, cursor) = old.edited(edits, end)
    val moved = text.text.length - old.text.length
    return Typed(text, if (start == end) TextRange(cursor) else TextRange(lineAt(old.text, start).first, end + moved))
}

/** The spaces in front of one line, a step more or a step less. */
private fun indented(text: String, line: IntRange, isFurtherIn: Boolean): TextEdit {
    val spaces = text.substring(line.first, line.last).takeWhile { it == ' ' || it == INDENT_SPACE.single() }.length
    // Spaces typed by hand count as the step they reach, as they do for readers.
    val steps = (spaces + SPACES_IN_A_STEP - 1) / SPACES_IN_A_STEP
    val wanted = (if (isFurtherIn) steps + 1 else steps - 1).coerceIn(0, MOST_STEPS)
    return TextEdit(line.first, line.first + spaces, INDENT_SPACE.repeat(wanted * SPACES_IN_A_STEP))
}

/** Ends the stanza at the cursor; the words after it start the next one. */
internal fun withStanzaBreak(old: EditorText, start: Int, end: Int): Typed {
    val before = newLinesAtEnd(old.text.substring(0, start))
    val after = newLinesAtStart(old.text.substring(end))
    val missing = (PARAGRAPH_GAP.length - before - after).coerceAtLeast(0)
    val changed = old.replace(start, end, "\n".repeat(missing), PlainLook)
    return Typed(changed, TextRange(start + missing + after))
}
