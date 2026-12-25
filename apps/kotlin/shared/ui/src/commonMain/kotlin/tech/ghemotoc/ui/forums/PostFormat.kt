/*
 * The five format buttons of a post: bold, italic, quote, list and link (S1-E16-24; a port of the
 * website's src/features/forums/lib/postFormatting.ts, change that first).
 * Who calls it: FormatBar.
 * What it calls next: nothing. PostFormatTest runs the website's cases.
 */
package tech.ghemotoc.ui.forums

/** The five buttons, in their order on the bar. */
enum class PostFormat { Bold, Italic, Quote, List, Link }

/** The text and what is selected in it; [start] and [end] are the same for a cursor. */
data class TextSelection(val text: String, val start: Int, val end: Int)

/** The address a new link starts with, selected so that the writer types over it. */
const val LINK_START = "https://"

private const val BOLD_MARK = "**"
private const val ITALIC_MARK = "*"
private const val QUOTE_MARK = "> "
private const val LIST_MARK = "- "

/** The brackets between a link's words and its address: "[", "](". */
private const val LINK_BRACKETS = 3

/** The text after a press of [format]. @param linkWords stand in for a link's words when nothing is selected. */
fun withFormat(before: TextSelection, format: PostFormat, linkWords: String): TextSelection = when (format) {
    PostFormat.Bold -> toggleWrap(before, BOLD_MARK)
    PostFormat.Italic -> toggleWrap(before, ITALIC_MARK)
    PostFormat.Quote -> toggleLines(before, QUOTE_MARK)
    PostFormat.List -> toggleLines(before, LIST_MARK)
    PostFormat.Link -> addLink(before, linkWords)
}

/** Puts [mark] around the selection, or takes it off again. */
private fun toggleWrap(before: TextSelection, mark: String): TextSelection {
    val (text, start, end) = before
    val ahead = text.take(start)
    val behind = text.drop(end)
    val hasMarks = ahead.endsWith(mark) && behind.startsWith(mark)
    // Italic's mark is also the inside of bold's, so a bold word isn't italic already.
    val isInsideBold = mark == ITALIC_MARK && ahead.endsWith(BOLD_MARK)
    if (hasMarks && !isInsideBold) {
        val bare = ahead.dropLast(mark.length) + text.substring(start, end) + behind.drop(mark.length)
        return TextSelection(bare, start - mark.length, end - mark.length)
    }
    // With nothing selected the cursor lands between the marks.
    val wrapped = ahead + mark + text.substring(start, end) + mark + behind
    return TextSelection(wrapped, start + mark.length, end + mark.length)
}

/** Makes the selection a link, with its address ready to be typed over. */
private fun addLink(before: TextSelection, linkWords: String): TextSelection {
    val (text, start, end) = before
    val words = if (start == end) linkWords else text.substring(start, end)
    val addressStart = start + words.length + LINK_BRACKETS
    return TextSelection(
        text.take(start) + "[$words]($LINK_START)" + text.drop(end),
        addressStart,
        addressStart + LINK_START.length,
    )
}

/** Puts [mark] in front of every line the selection touches, or takes it off when each has it. */
private fun toggleLines(before: TextSelection, mark: String): TextSelection {
    val (text, start, end) = before
    val blockStart = text.take(start).lastIndexOf('\n') + 1
    val blockEnd = text.indexOf('\n', end).takeIf { it >= 0 } ?: text.length
    val lines = text.substring(blockStart, blockEnd).split('\n')
    val isMarked = lines.all { it.startsWith(mark) }
    val block = lines.joinToString("\n") { if (isMarked) it.removePrefix(mark) else mark + it }
    // The cursor stays on the same words; a selection grows to the changed lines.
    val shift = if (isMarked) -mark.length else mark.length
    val newStart = maxOf(blockStart, start + shift)
    val newEnd = if (start == end) newStart else blockStart + block.length
    return TextSelection(text.take(blockStart) + block + text.drop(blockEnd), newStart, newEnd)
}
