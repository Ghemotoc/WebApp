/*
 * Bulleted lists in the editor's text (S1-E16-43; the website's List button).
 * Who calls it: TypingRules.kt after each key in prose, and ChapterEditorState for the List button.
 * What it calls next: EditorText.
 *
 * A list is one paragraph whose lines each start with a [BULLET]. The bullet is part of the text, so
 * the cursor and the keyboard need no rules of their own; these rules only keep it whole: it is at
 * the start of a line, it comes and goes in one press, and a list never shares a paragraph with words.
 */
package tech.ghemotoc.ui.write

import androidx.compose.ui.text.TextRange

/** Starts an item. The space is one that nobody types, so a typed bullet stays a word. */
internal const val BULLET = "•\u00A0"

/** One item to the next. */
private const val NEXT_ITEM = "\n$BULLET"

private val newLines = Regex("\n+")

/** Whether the line starting at [start] is an item. */
internal fun isItem(text: String, start: Int): Boolean = text.startsWith(BULLET, start)

/** Whether a paragraph with these words is a list. */
internal fun isList(words: String): Boolean = words.startsWith(BULLET)

/** [words] as they go into the item at a cursor: each line of them is an item. */
internal fun asItems(words: String): String = newLines.replace(words, NEXT_ITEM)

/** Enter on an item without words: the list ends there, and the cursor stands in a paragraph under it. */
internal fun afterEmptyItem(old: EditorText, line: IntRange): Typed {
    val before = old.text.substring(0, line.first)
    val after = old.text.substring(line.last)
    val gapBefore = if (before.isEmpty()) "" else "\n".repeat(PARAGRAPH_GAP.length - newLinesAtEnd(before))
    val gapAfter = if (after.isEmpty()) "" else "\n".repeat(PARAGRAPH_GAP.length - newLinesAtStart(after))
    val changed = old.replace(line.first, line.last, gapBefore + gapAfter, PlainLook)
    return Typed(changed, TextRange(line.first + gapBefore.length))
}

/**
 * A deletion that takes a part of a bullet takes all of it: the first item becomes a paragraph, and
 * a later one joins the item before.
 */
internal fun withWholeBullet(old: String, change: TextChange): TextChange {
    val line = lineAt(old, change.start)
    val bulletEnd = line.first + BULLET.length
    if (change.words.isNotEmpty() || change.start >= bulletEnd || !isItem(old, line.first)) return change
    val isLaterItem = line.first > 0 && paragraphAt(old, line.first).first < line.first
    val isWholeLine = change.start == line.first && change.end > bulletEnd
    val start = if (isLaterItem && !isWholeLine) line.first - 1 else line.first
    return change.copy(start = start, end = maxOf(change.end, bulletEnd))
}

/** Puts the page right after a change: no bullet inside a line, and an empty line around each list. */
internal fun withTidyLists(typed: Typed): Typed {
    if (BULLET !in typed.text.text) return typed
    val (whole, place) = typed.text.edited(strayBullets(typed.text.text), typed.selection.end)
    val (text, cursor) = whole.edited(gapsAroundLists(whole.text), place)
    return Typed(text, TextRange(cursor))
}

/** The bullets that a joined line left behind its first word. */
private fun strayBullets(text: String): List<TextEdit> =
    Regex(BULLET).findAll(text).map { it.range.first }
        .filter { it > 0 && text[it - 1] != '\n' }
        .map { TextEdit(it, it + BULLET.length, "") }.toList()

/** The new lines missing or left over between a list and what stands beside it. */
private fun gapsAroundLists(text: String): List<TextEdit> = newLines.findAll(text).mapNotNull { gap ->
    val isAfterItem = isItem(text, lineAt(text, gap.range.first).first)
    val isBeforeItem = isItem(text, gap.range.last + 1)
    val count = gap.value.length
    when {
        isAfterItem && isBeforeItem && count == PARAGRAPH_GAP.length -> TextEdit(gap.range.first, gap.range.first + 1, "")
        isAfterItem != isBeforeItem && count == 1 -> TextEdit(gap.range.first, gap.range.last + 1, PARAGRAPH_GAP)
        else -> null
    }
}.toList()

/** Whether every line from [start] to [end] is an item. */
internal fun areItems(text: String, start: Int, end: Int): Boolean =
    listLines(text, start, end).let { lines -> lines.isNotEmpty() && lines.all { isItem(text, it.first) } }

/** The List button: the selected lines become items, or paragraphs when they are items already. */
internal fun withListToggled(old: EditorText, start: Int, end: Int): Typed {
    val lines = listLines(old.text, start, end)
    val isOn = lines.isNotEmpty() && lines.all { isItem(old.text, it.first) }
    val plain = lines.fold(old) { text, line -> text.withKind(line.first, line.last, ParagraphKind.Body) }
    // An empty paragraph starts a list of its own.
    val places = if (lines.isEmpty()) listOf(start) else lines.map { it.first }
    val edits = if (isOn) {
        places.map { TextEdit(it, it + BULLET.length, "") } + gapsBetween(old.text, lines)
    } else {
        places.filterNot { isItem(old.text, it) }.map { TextEdit(it, it, BULLET) }
    }
    val (text, cursor) = plain.edited(edits, end)
    return withTidyLists(Typed(text, TextRange(cursor)))
}

/** Items that become paragraphs each need an empty line after them. */
private fun gapsBetween(text: String, lines: List<IntRange>): List<TextEdit> =
    lines.dropLast(1).filter { text.startsWith(NEXT_ITEM, it.last) }.map { TextEdit(it.last, it.last, "\n") }

/** The lines with words between [start] and [end]; a scene break is never an item. */
private fun listLines(text: String, start: Int, end: Int): List<IntRange> {
    val lines = mutableListOf<IntRange>()
    var place = start
    while (place <= end) {
        val line = lineAt(text, place)
        if (!line.hasNoWords && text.substring(line.first, line.last).trim() != SCENE_BREAK) lines.add(line)
        place = line.last + 1
    }
    return lines
}
