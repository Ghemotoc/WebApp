/*
 * Which languages are written from right to left, and the same for words whose language nobody told
 * us (S1-E16-32, S1-E16-62; Kotlin port of the website's src/lib/text-direction.ts).
 * contracts/rule-cases/text-direction.json holds the cases that both pass.
 * Who calls it: every text of a story, through inLanguage(); members' own words; the file of a
 * downloaded classic, whose pages say which way they run.
 * What it calls next: nothing.
 */
package tech.ghemotoc.core.rules

/**
 * The languages by their primary subtag: two letters where ISO 639-1 has a code, three for the rest.
 * Dari is "prs", or "fa-AF" as a region of Persian; "iw" and "ji" are old codes of Hebrew and Yiddish.
 */
private val rightToLeftLanguages = setOf(
    "ar", "arc", "arz", "ckb", "dv", "fa", "glk", "he", "iw", "ji", "lrc",
    "mzn", "nqo", "pnb", "prs", "ps", "sd", "syr", "ug", "ur", "yi",
)

/** The scripts, for a tag that names its script ("ku-Arab"). */
private val rightToLeftScripts = setOf("arab", "hebr", "syrc", "thaa", "nkoo")

/** How long a script's name is in a language tag. */
private const val SCRIPT_LENGTH = 4

/**
 * Whether text in a language runs from right to left.
 *
 * @param languageTag a BCP 47 tag, such as "he", "fa-AF" or "ku-Arab".
 */
fun isRightToLeft(languageTag: String): Boolean {
    val subtags = languageTag.lowercase().split('-', '_')
    // A named script decides first: Kurdish turns in Arabic letters and doesn't in Latin ones.
    val script = subtags.drop(1).firstOrNull { it.length == SCRIPT_LENGTH }
    return if (script != null) script in rightToLeftScripts else subtags.first() in rightToLeftLanguages
}

/** Hebrew, Arabic, Syriac, Thaana and N'Ko with their additions, and the older forms of their letters. */
private val rightToLeftLetters = listOf('\u0590'..'\u08FF', '\uFB1D'..'\uFDFF', '\uFE70'..'\uFEFF')

/**
 * The alphabets without italics: those from right to left, the Indian ones, Thai, Lao, Tibetan,
 * Burmese, Khmer, Korean, Japanese and Chinese. Latin, Greek and Cyrillic have them.
 */
private val lettersWithoutItalics = rightToLeftLetters + listOf(
    '\u0900'..'\u109F',
    '\u1100'..'\u11FF',
    '\u1780'..'\u17FF',
    '\u3040'..'\u318F',
    '\u3400'..'\u9FFF',
    '\uAC00'..'\uD7AF',
    '\uF900'..'\uFAFF',
)

/** The first letter, past quotes, numbers, spaces and emoji, is in one of [alphabets]. */
private fun String.startsIn(alphabets: List<CharRange>): Boolean {
    val first = firstOrNull { it.isLetter() } ?: return false
    return alphabets.any { first in it }
}

/**
 * Whether words run from right to left when nobody told us their language, such as a comment. Their
 * first letter decides, as it does on the website.
 */
fun startsRightToLeft(words: String): Boolean = words.startsIn(rightToLeftLetters)

/**
 * Whether [words] may lean. An alphabet without italics stays upright, because a phone would only
 * tilt its letters by force (S1-E18-51).
 */
fun hasItalics(words: String): Boolean = !words.startsIn(lettersWithoutItalics)

/**
 * Keeps a name or a title apart from the facts around it. Without it, an Arabic pen name pulls the
 * number or the dot after it to its wrong side. Two invisible signs do it: U+2068 opens and U+2069
 * closes (Unicode Standard Annex 9).
 *
 * @return the same words, between the two signs only when they hold a letter from right to left.
 */
fun keptApart(words: String): String =
    if (words.any { letter -> rightToLeftLetters.any { letter in it } }) "\u2068$words\u2069" else words
