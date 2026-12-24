/*
 * What one press of a key does to the text of the chapter editor (S1-E16-13).
 * Who calls it: ChapterEditorState, for each change of a text field.
 * What it calls next: EditorText.
 *
 * A phone's keyboard only tells the text before and after, so the change is found by comparing the
 * two. Then the rules of the page apply: in prose Enter starts a new paragraph, so new lines come
 * and go in pairs; in a poem Enter starts a new line, and Enter twice a new stanza.
 */
package tech.ghemotoc.ui.write

import androidx.compose.ui.text.TextRange

/** The text after a change, and where the cursor or the selection is. */
internal data class Typed(val text: EditorText, val selection: TextRange)

/** New lines in a row, however many. */
private val newLines = Regex("\n+")

/** The old characters from [start] to [end] became [words]. */
internal data class TextChange(val start: Int, val end: Int, val words: String)

/**
 * Finds what changed between [old] and [new].
 *
 * @param cursor where the cursor is in [new]. The text behind it is compared first, because "aa"
 *   typed after "a" would otherwise count as typed in front of it.
 */
internal fun changeBetween(old: String, new: String, cursor: Int): TextChange {
    val mostBehind = minOf(new.length - cursor, old.length)
    var behind = 0
    while (behind < mostBehind && old[old.length - 1 - behind] == new[new.length - 1 - behind]) behind++
    val mostBefore = minOf(old.length, new.length) - behind
    var before = 0
    while (before < mostBefore && old[before] == new[before]) before++
    return TextChange(before, old.length - behind, new.substring(before, new.length - behind))
}

/**
 * Applies [change] by the rules above.
 *
 * @param look the look for the new words, or null to go on as the words before them.
 */
internal fun afterTyping(old: EditorText, change: TextChange, isPoem: Boolean, look: CharacterLook? = null): Typed {
    val typed = change.words.filter { it != FOOTNOTE_SIGN && it != '\r' }
    val words = if (isPoem) typed else newLines.replace(typed, PARAGRAPH_GAP)
    val isExtraEnter = !isPoem && words == PARAGRAPH_GAP && change.start == change.end && isEmptyParagraph(old.text, change.start)
    // Enter on a paragraph that is still empty would only make the page longer.
    if (isExtraEnter) return Typed(old, TextRange(change.start))
    val changed = old.replace(change.start, change.end, words, look)
    val cursor = change.start + words.length
    if (isPoem || words.isNotEmpty() || !leavesHalfAGap(old.text, change, changed.text)) return Typed(changed, TextRange(cursor))
    // Backspace took one half of the empty line between two paragraphs: the other half goes too.
    val half = if (cursor > 0 && changed.text[cursor - 1] == '\n') cursor - 1 else cursor
    return Typed(changed.replace(half, half + 1, ""), TextRange(half))
}

/** Puts a scene break where the cursor is, with the cursor in the paragraph after it. */
internal fun withSceneBreak(old: EditorText, start: Int, end: Int): Typed {
    val before = old.text.substring(0, start)
    val after = old.text.substring(end)
    val newLinesBefore = if (before.isEmpty()) 0 else PARAGRAPH_GAP.length - newLinesAtEnd(before)
    val newLinesAfter = PARAGRAPH_GAP.length - newLinesAtStart(after)
    val words = "\n".repeat(newLinesBefore) + SCENE_BREAK + "\n".repeat(newLinesAfter)
    val changed = old.replace(start, end, words, PlainLook)
    return Typed(changed, TextRange(start + words.length + (PARAGRAPH_GAP.length - newLinesAfter)))
}

/**
 * Moves a place that lies inside the empty line between two paragraphs to the nearer paragraph, so
 * nothing is typed between the two new lines. A poem may hold a cursor anywhere.
 *
 * @param isForward whether the cursor came from the text before it.
 */
internal fun outOfGap(text: String, place: Int, isPoem: Boolean, isForward: Boolean): Int {
    if (isPoem) return place
    val before = newLinesBefore(text, place)
    val all = before + newLinesFrom(text, place)
    val isInsideAPair = all % 2 == 0 && before % 2 == 1
    if (!isInsideAPair) return place
    return if (isForward) place + 1 else place - 1
}

/** True where a paragraph has no words yet. */
private fun isEmptyParagraph(text: String, place: Int): Boolean {
    val startsHere = place == 0 || text[place - 1] == '\n'
    val endsHere = place == text.length || text[place] == '\n'
    return startsHere && endsHere
}

/** Whether a deletion took an odd number of new lines from places that had them in pairs. */
private fun leavesHalfAGap(old: String, change: TextChange, new: String): Boolean {
    val wasWhole = newLinesAround(old, change.start) % 2 == 0 && newLinesAround(old, change.end) % 2 == 0
    return wasWhole && newLinesAround(new, change.start) % 2 == 1
}

private fun newLinesAround(text: String, place: Int): Int = newLinesBefore(text, place) + newLinesFrom(text, place)

private fun newLinesBefore(text: String, place: Int): Int {
    var count = 0
    while (place - count > 0 && text[place - count - 1] == '\n') count++
    return count
}

private fun newLinesFrom(text: String, place: Int): Int {
    var count = 0
    while (place + count < text.length && text[place + count] == '\n') count++
    return count
}

/** New lines at the end of [text], as far as a gap needs them. */
private fun newLinesAtEnd(text: String): Int = newLinesBefore(text, text.length).coerceAtMost(PARAGRAPH_GAP.length)

/** New lines at the start of [text], as far as a gap needs them. */
private fun newLinesAtStart(text: String): Int = newLinesFrom(text, 0).coerceAtMost(PARAGRAPH_GAP.length)
