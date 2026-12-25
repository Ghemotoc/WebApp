/*
 * Finds help pages and questions by what a member types (S1-E16-22; the same rule as the website's
 * src/features/website/lib/helpSearch.ts).
 * Who calls it: Help center.
 * What it calls next: plainWords(); everything it looks through is already on the phone.
 */
package tech.ghemotoc.ui.help

import tech.ghemotoc.data.HelpContent
import tech.ghemotoc.data.HelpPage
import tech.ghemotoc.ui.forums.plainWords
import tech.ghemotoc.ui.pagetext.brandedWords

/** Accented letters, and curly apostrophes, with what each is found by, for the languages the site is written in or getting. */
private val plainLetters: Map<Char, Char> = buildMap {
    mapOf(
        'a' to "ăâàáãäåāą", 'c' to "çćč", 'd' to "đď", 'e' to "èéêëēęě", 'g' to "ğ", 'i' to "îìíïī", 'l' to "ł",
        'n' to "ñńň", 'o' to "òóôõöøō", 'r' to "ř", 's' to "șşśš", 't' to "țţť", 'u' to "ùúûüūů", 'y' to "ýÿ", 'z' to "žźż",
        '\'' to "‘’",
    ).forEach { (plain, accented) -> accented.forEach { put(it, plain) } }
}

/** [text] in lower case without accents and with straight apostrophes, so "sterge" finds "Șterge" and "can't" finds "can’t". */
internal fun foldedForSearch(text: String): String =
    text.lowercase().map { plainLetters[it] ?: it }.joinToString("")

/**
 * The pages and questions that hold every word of [query]: pages with the words in the title first,
 * then those with the topic's help, then those that hold them only in their text (S1-E5-30). Each
 * group keeps the pages' own order.
 */
fun HelpContent.matching(query: String): HelpContent {
    val words = foldedForSearch(query).split(Regex("\\s+")).filter { it.isNotEmpty() }
    if (words.isEmpty()) return this
    val ranked = pages.mapNotNull { page -> rankOf(page, words)?.let { rank -> page to rank } }
    return HelpContent(
        ranked.sortedBy { (_, rank) -> rank }.map { (page, _) -> page },
        questions.filter { holdsAll(words, it.question, plainWords(it.answer)) },
    )
}

/** 0 when the title holds [words], 1 with the topic, 2 only with the text, null when a word is nowhere. */
private fun rankOf(page: HelpPage, words: List<String>): Int? = when {
    holdsAll(words, page.title) -> 0
    holdsAll(words, page.title, page.section) -> 1
    // Without the marks, so the address inside a link never counts as a word.
    holdsAll(words, page.title, page.section, plainWords(page.body)) -> 2
    else -> null
}

/** Whether each of [words] stands somewhere in [texts]. */
private fun holdsAll(words: List<String>, vararg texts: String): Boolean {
    val folded = foldedForSearch(brandedWords(texts.joinToString(" ")))
    return words.all { it in folded }
}
