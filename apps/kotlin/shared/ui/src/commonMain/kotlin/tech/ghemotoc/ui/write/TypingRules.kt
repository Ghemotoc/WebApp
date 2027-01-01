/*
 * What one press of a key does to the text of the chapter editor (S1-E16-13).
 * Who calls it: ChapterEditorState, for each change of a text field.
 * What it calls next: EditorText, ListRules.kt and PlayRules.kt.
 *
 * A phone's keyboard only tells the text before and after, so the change is found by comparing the
 * two. Then the rules of the page apply: in prose Enter starts a new paragraph, so new lines come
 * and go in pairs, or a new item in a list (ListRules.kt); in a play it goes from a name to its line
 * and on to the next name (PlayRules.kt); in a poem it starts a new line, and Enter twice a new stanza.
 */
package tech.ghemotoc.ui.write

import androidx.compose.ui.text.TextRange

/**
 * The text after a change, and where the cursor or the selection is.
 *
 * @property emptyKind what the paragraph at the cursor is while it has no words, when that isn't
 *   what its place says.
 */
internal data class Typed(val text: EditorText, val selection: TextRange, val emptyKind: ParagraphKind? = null)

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
 * @param emptyKind what was chosen for the paragraph at the cursor while it has no words.
 */
internal fun afterTyping(
    old: EditorText,
    change: TextChange,
    layout: WritingLayout,
    look: CharacterLook? = null,
    emptyKind: ParagraphKind? = null,
): Typed {
    val typed = change.copy(words = change.words.filter { it != FOOTNOTE_SIGN && it != '\r' })
    return when (layout) {
        WritingLayout.Poem -> Typed(old.replace(typed.start, typed.end, typed.words, look), TextRange(typed.start + typed.words.length))
        WritingLayout.Play -> afterPlayKey(old, typed, emptyKind) ?: afterProseKey(old, typed, look)
        WritingLayout.Prose -> afterListKey(old, typed) ?: withTidyLists(afterProseKey(old, withWholeBullet(old.text, typed), look))
    }
}

/** Enter in a list, or null for any other key. */
private fun afterListKey(old: EditorText, change: TextChange): Typed? {
    val line = lineAt(old.text, change.start)
    if ('\n' !in change.words || !isItem(old.text, line.first)) return null
    val isEmptyItem = line.last - line.first == BULLET.length && change.start == change.end
    if (isEmptyItem && change.words.isBlank()) return afterEmptyItem(old, line)
    val words = asItems(change.words)
    return withTidyLists(Typed(old.replace(change.start, change.end, words), TextRange(change.start + words.length)))
}

/** Typing where new lines come and go in pairs. */
private fun afterProseKey(old: EditorText, change: TextChange, look: CharacterLook?): Typed {
    val words = newLines.replace(change.words, PARAGRAPH_GAP)
    val isExtraEnter = words == PARAGRAPH_GAP && change.start == change.end && paragraphAt(old.text, change.start).hasNoWords
    // Enter on a paragraph that is still empty would only make the page longer.
    if (isExtraEnter) return Typed(old, TextRange(change.start))
    val changed = old.replace(change.start, change.end, words, look)
    val cursor = change.start + words.length
    if (words.isNotEmpty()) return Typed(changed, TextRange(cursor))
    if (!leavesHalfAGap(old.text, change, changed.text)) return Typed(withOneKind(changed, cursor), TextRange(cursor))
    // Backspace took one half of the empty line between two paragraphs: the other half goes too.
    val half = if (cursor > 0 && changed.text[cursor - 1] == '\n') cursor - 1 else cursor
    return Typed(withOneKind(changed.replace(half, half + 1, ""), half), TextRange(half))
}

/** Two paragraphs that were joined are one kind: that of the first. */
private fun withOneKind(text: EditorText, place: Int): EditorText {
    val paragraph = paragraphAt(text.text, place)
    if (paragraph.hasNoWords) return text
    val kind = text.looks[paragraph.first].kind
    val isMixed = (paragraph.first until paragraph.last).any { text.looks[it].kind != kind }
    return if (isMixed) text.withKind(paragraph.first, paragraph.last, kind) else text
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
 * Moves a place where nothing can be typed to the nearer one that takes words: out of the empty line
 * between two paragraphs, and out of a bullet. A poem may hold a cursor anywhere.
 *
 * @param from where the cursor was.
 */
internal fun placeForWords(text: String, place: Int, layout: WritingLayout, from: Int): Int = when (layout) {
    WritingLayout.Poem -> place
    WritingLayout.Play -> outOfGap(text, place, isForward = place > from)
    WritingLayout.Prose -> outOfBullet(text, outOfGap(text, place, isForward = place > from), from)
}

private fun outOfGap(text: String, place: Int, isForward: Boolean): Int {
    val before = newLinesBefore(text, place)
    val all = before + newLinesFrom(text, place)
    val isInsideAPair = all % 2 == 0 && before % 2 == 1
    if (!isInsideAPair) return place
    return if (isForward) place + 1 else place - 1
}

/** Past the bullet, or to the line above when the cursor went back from the item's first letter. */
private fun outOfBullet(text: String, place: Int, from: Int): Int {
    val start = lineAt(text, place).first
    val words = start + BULLET.length
    if (!isItem(text, start) || place >= words) return place
    return if (from == words && start > 0) outOfGap(text, start - 1, isForward = false) else words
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
internal fun newLinesAtEnd(text: String): Int = newLinesBefore(text, text.length).coerceAtMost(PARAGRAPH_GAP.length)

/** New lines at the start of [text], as far as a gap needs them. */
internal fun newLinesAtStart(text: String): Int = newLinesFrom(text, 0).coerceAtMost(PARAGRAPH_GAP.length)
