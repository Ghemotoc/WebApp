/*
 * Finds help pages and questions by what a member types (S1-E16-22; the same rule as the website's
 * src/features/website/lib/helpSearch.ts).
 * Who calls it: Help center.
 * What it calls next: nothing; everything it looks through is already on the phone.
 */
package tech.ghemotoc.ui.help

import tech.ghemotoc.data.HelpContent
import tech.ghemotoc.ui.pagetext.brandedWords

/** Accented letters and the letter each is found by, for the languages the site is written in or getting. */
private val plainLetters: Map<Char, Char> = buildMap {
    mapOf(
        'a' to "ăâàáãäåāą", 'c' to "çćč", 'd' to "đď", 'e' to "èéêëēęě", 'g' to "ğ", 'i' to "îìíïī", 'l' to "ł",
        'n' to "ñńň", 'o' to "òóôõöøō", 'r' to "ř", 's' to "șşśš", 't' to "țţť", 'u' to "ùúûüūů", 'y' to "ýÿ", 'z' to "žźż",
    ).forEach { (plain, accented) -> accented.forEach { put(it, plain) } }
}

/** [text] in lower case without accents, so "sterge" finds "Șterge". */
internal fun foldedForSearch(text: String): String =
    text.lowercase().map { plainLetters[it] ?: it }.joinToString("")

/** The pages whose title or topic, and the questions whose words, hold every word of [query]. */
fun HelpContent.matching(query: String): HelpContent {
    val words = foldedForSearch(query).split(Regex("\\s+")).filter { it.isNotEmpty() }
    fun holdsAll(vararg texts: String): Boolean {
        val folded = foldedForSearch(brandedWords(texts.joinToString(" ")))
        return words.all { it in folded }
    }
    return HelpContent(
        pages.filter { holdsAll(it.title, it.section) },
        questions.filter { holdsAll(it.question, it.answer) },
    )
}
