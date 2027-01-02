/*
 * Which words of a paragraph stand where on the screen (S1-E16-36; board B12). What is shown isn't
 * quite the text: a footnote's number stands between the words, and a poem is drawn line by line.
 * Who calls it: PassagePicker, which knows where the finger is.
 * What it calls next: nothing. PassageWordsTest covers every function.
 */
package tech.ghemotoc.ui.passage

import tech.ghemotoc.ui.notes.ChosenWords

/** A run of characters. @property end the place after the last one. */
data class WordSpan(val start: Int, val end: Int) {
    /** Both runs and what is between them. */
    fun joinedWith(other: WordSpan): WordSpan = WordSpan(minOf(start, other.start), maxOf(end, other.end))
}

/**
 * Selected words.
 *
 * @property part the place of their paragraph, stanza or speech in the chapter.
 * @property words where they stand in its text.
 */
data class Passage(val part: Int, val words: WordSpan)

/** A text on the screen. @property marks where the footnotes' numbers stand in it. */
class ShownText(val text: String, val marks: List<WordSpan> = emptyList()) {
    /** The writer's words alone, in one line. */
    val words: String = oneLineOf(text.filterIndexed { place, _ -> marks.none { place in it.start until it.end } })

    /** How many of the characters before [offset] are the writer's. */
    fun toWords(offset: Int): Int = offset - marks.sumOf { (minOf(offset, it.end) - it.start).coerceAtLeast(0) }

    /** Where the writer's character at [offset] is shown: after a footnote's number that stands before it. */
    fun toShown(offset: Int): Int = marks.fold(offset) { shown, mark -> if (mark.start <= shown) shown + mark.end - mark.start else shown }
}

/** A line break takes one character, as the space does that is drawn for it in prose. */
private fun oneLineOf(text: String): String = text.replace('\n', ' ')

/**
 * Where each of the texts starts in a paragraph's own text.
 *
 * @param plain the paragraph's text without its footnotes.
 * @param texts what is on the screen, from the top down.
 * @return a place for each text, or null for one whose words aren't in the paragraph.
 */
fun startsIn(plain: String, texts: List<ShownText>): List<Int?> {
    val whole = oneLineOf(plain)
    var from = 0
    return texts.map { shown ->
        // A name in a film script is drawn in capitals and written as the writer likes (S1-E16-90).
        val start = whole.indexOf(shown.words, from).takeIf { it >= 0 } ?: whole.indexOf(shown.words, from, ignoreCase = true)
        if (start < 0) return@map null
        from = start + shown.words.length
        start
    }
}

/**
 * The words a note, a quote or the clipboard takes.
 *
 * @param plain the text they stand in. Its line breaks stay, without the spaces that set a line in.
 */
fun wordsAt(plain: String, span: WordSpan): ChosenWords {
    val words = plain.substring(span.start, span.end)
    val lines = if ('\n' in words) words.split('\n').joinToString("\n") { it.trim() }.trim() else words
    return ChosenWords(lines, span.start, span.end)
}

/** True when the character at [offset] is in one of the words readers put notes on. */
fun isOnNotedWords(plain: String, notedWords: List<String>, offset: Int): Boolean = notedWords.any { words ->
    val start = oneLineOf(plain).indexOf(oneLineOf(words))
    words.isNotBlank() && start >= 0 && offset in start until start + words.length
}
