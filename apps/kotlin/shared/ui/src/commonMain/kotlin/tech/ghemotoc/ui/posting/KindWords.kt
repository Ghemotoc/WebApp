/*
 * Whether typed words hold a phrase from the kind-words lists (S1-E16-36; a port of the website's
 * src/features/comments/lib/kindWords.ts).
 * Who calls it: BeforePosting.
 * What it calls next: decomposed() of each platform. KindWordsTest covers it.
 *
 * Only this phone looks at the words; nothing is recorded and nothing is ever blocked.
 */
package tech.ghemotoc.ui.posting

import tech.ghemotoc.ui.platform.decomposed

/** The accents that stand on their own once a letter is taken apart. */
private val accents = setOf(CharCategory.NON_SPACING_MARK, CharCategory.COMBINING_SPACING_MARK, CharCategory.ENCLOSING_MARK)

/** Text as the check compares it: lower case, no accents, straight apostrophes. */
internal fun foldForKindWords(text: String): String =
    text.decomposed().filterNot { it.category in accents }.replace('‘', '\'').replace('’', '\'').lowercase()

/** The words of a text. */
private fun wordsIn(text: String): List<String> = text.split(Regex("\\s+")).filter { it.isNotEmpty() }

/**
 * True when [text] holds one of [phrases] as whole words: "idiot" is in "you idiot!" and isn't in
 * "idiotproof". A run of spaces counts as one.
 */
fun hasUnkindWords(text: String, phrases: List<String>): Boolean {
    val folded = wordsIn(foldForKindWords(text)).joinToString(" ")
    return phrases.any { holdsPhrase(folded, wordsIn(foldForKindWords(it)).joinToString(" ")) }
}

/** Looks at every place [phrase] stands at, until one has no letter or digit touching it. */
private fun holdsPhrase(text: String, phrase: String): Boolean {
    if (phrase.isEmpty()) return false
    var start = text.indexOf(phrase)
    while (start >= 0) {
        val before = text.getOrNull(start - 1)
        val after = text.getOrNull(start + phrase.length)
        if (before?.isLetterOrDigit() != true && after?.isLetterOrDigit() != true) return true
        start = text.indexOf(phrase, start + 1)
    }
    return false
}
