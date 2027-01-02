/*
 * The first letter of a name as a reader of its alphabet sees it (S1-E18-52; Kotlin port of the
 * website's src/lib/first-letter.ts). In Hindi, Bengali and Thai one letter on the page is often
 * several characters in the text. contracts/rule-cases/first-letter.json holds the cases that both pass.
 * Who calls it: the circle with a member's initials and the covers that draw one big letter.
 * What it calls next: nothing.
 */
package tech.ghemotoc.core.rules

/** Accents, vowel signs and other marks that are drawn on the letter before them. */
private val marks = setOf(
    CharCategory.NON_SPACING_MARK,
    CharCategory.ENCLOSING_MARK,
    CharCategory.COMBINING_SPACING_MARK,
)

/** The Thai and Lao vowels that are written before the consonant they belong to. */
private val vowelsBeforeLetter = listOf('\u0E40'..'\u0E44', '\u0EC0'..'\u0EC4')

/**
 * The signs that join a consonant to the next one in Devanagari, Bengali, Gurmukhi, Gujarati, Odia,
 * Telugu, Kannada and Malayalam. Tamil has the sign too, but draws its letters apart.
 */
private const val JOINING_SIGNS = "\u094D\u09CD\u0A4D\u0ACD\u0B4D\u0C4D\u0CCD\u0D4D"

/** The invisible joiner, which holds together Sinhala letters and emoji such as a family. */
private const val JOINER = '\u200D'

/** The invisible sign that keeps two letters apart; it is part of the letter before it. */
private const val NON_JOINER = '\u200C'

/** The second halves of the skin colours that follow an emoji; the first half is always D83C. */
private val skinColourSecondHalves = '\uDFFB'..'\uDFFF'

/** How many characters the letter at [index] takes: two for one outside the basic plane, else one. */
private fun String.lengthAt(index: Int): Int =
    if (this[index].isHighSurrogate() && index + 1 < length && this[index + 1].isLowSurrogate()) 2 else 1

/** Whether the character at [index] is drawn with the one before it. */
private fun String.isDrawnWithTheOneBefore(index: Int): Boolean {
    val next = this[index]
    val isSkinColour = next == '\uD83C' && getOrNull(index + 1)?.let { it in skinColourSecondHalves } == true
    return next.category in marks || next == JOINER || next == NON_JOINER || isSkinColour
}

/** Whether [last] holds on to the letter after it. */
private fun holdsTheNext(last: Char): Boolean =
    last == JOINER || last in JOINING_SIGNS || vowelsBeforeLetter.any { last in it }

/**
 * The first letter of [text], with everything that is drawn with it, or "" for an empty text.
 */
fun firstLetterOf(text: String): String {
    val trimmed = text.trim()
    if (trimmed.isEmpty()) return ""
    var end = trimmed.lengthAt(0)
    while (end < trimmed.length) {
        // A joining sign at the end of a word joins nothing to the space after it.
        val isJoined = holdsTheNext(trimmed[end - 1]) && !trimmed[end].isWhitespace()
        if (!isJoined && !trimmed.isDrawnWithTheOneBefore(end)) break
        end += trimmed.lengthAt(end)
    }
    return trimmed.substring(0, end)
}
