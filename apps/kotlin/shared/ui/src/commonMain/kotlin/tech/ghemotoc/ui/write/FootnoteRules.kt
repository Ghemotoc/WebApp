/*
 * Footnotes and links in the editor's text (S1-E16-43; BOOKS-D05b and the website's link dialog,
 * board D13).
 * Who calls it: ChapterEditorState; CompareVersions for the numbers.
 * What it calls next: EditorText.
 */
package tech.ghemotoc.ui.write

import androidx.compose.ui.text.TextRange

/** The longest footnote (chapter_body_problem() in the database). */
internal const val LONGEST_NOTE = 600

/** What a link may start with (src/lib/safe-links.ts). */
private val linkStarts = listOf("http://", "https://", "mailto:")

private val storedNote = Regex("""(?<!\\)]\(footnote:\)""")

/** How many footnotes [section] holds; the ones in a kept part count too, or the numbers would be wrong. */
internal fun notesIn(section: ChapterSection): Int = when (section) {
    is ChapterSection.Written -> section.text.text.count { it == FOOTNOTE_SIGN }
    is ChapterSection.Kept -> storedNote.findAll(section.markdown).count()
    is ChapterSection.Picture -> 0
}

/** The footnote the cursor stands beside, or null. */
internal fun noteBeside(text: String, selection: TextRange): Int? =
    listOf(selection.max - 1, selection.max).firstOrNull { text.getOrNull(it) == FOOTNOTE_SIGN }

/** Puts a new footnote after the selected words, or gives the one at [place] other words. */
internal fun withNote(old: EditorText, place: Int, isNew: Boolean, note: String): EditorText {
    val kind = if (isNew) old.lookForTypingAt(place).kind else old.looks[place].kind
    val look = CharacterLook(note = note.trim().replace(Regex("\\s+"), " "), kind = kind)
    return old.replace(place, if (isNew) place else place + 1, FOOTNOTE_SIGN.toString(), look)
}

/** A link in the text. @property address where it goes, or null for words that are no link yet. */
internal data class LinkSpot(val start: Int, val end: Int, val address: String?)

/** The link at the selection: all of its words when the cursor only stands in it. */
internal fun linkAt(text: EditorText, selection: TextRange): LinkSpot {
    val address = text.looks.getOrNull(if (selection.collapsed) selection.min - 1 else selection.min)?.link
    if (address == null || !selection.collapsed) return LinkSpot(selection.min, selection.max, address)
    var start = selection.min
    var end = selection.min
    while (start > 0 && text.looks[start - 1].link == address) start--
    while (end < text.looks.size && text.looks[end].link == address) end++
    return LinkSpot(start, end, address)
}

/** Whether a link may go to [address]. */
fun isAllowedAddress(address: String): Boolean {
    val start = linkStarts.find { address.startsWith(it, ignoreCase = true) } ?: return false
    return address.length > start.length && address.none { it.isWhitespace() || it in "()<>\\" }
}

/** Makes the words at [spot] open [address], or plain again when it is null. Without words the address is the word. */
internal fun withLink(old: EditorText, spot: LinkSpot, address: String?): Typed {
    if (spot.start == spot.end) {
        if (address == null) return Typed(old, TextRange(spot.end))
        val look = old.lookForTypingAt(spot.start).copy(link = address)
        return Typed(old.replace(spot.start, spot.end, address, look), TextRange(spot.start + address.length))
    }
    val looks = old.looks.mapIndexed { index, look ->
        // A new line and a footnote are never part of a link.
        val isWord = index in spot.start until spot.end && old.text[index] != '\n' && look.note == null
        if (isWord) look.copy(link = address) else look
    }
    return Typed(old.copy(looks = looks), TextRange(spot.end))
}
