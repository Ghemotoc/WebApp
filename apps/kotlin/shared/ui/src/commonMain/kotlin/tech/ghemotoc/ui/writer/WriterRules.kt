/*
 * Small rules of the writer's page: the initials and the website's short form (APPS-HUB-6; the
 * website's src/features/people/lib/formatting.ts and websiteHost.ts).
 * Who calls it: WriterHead.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.writer

/** The most initials a circle holds. */
private const val INITIALS = 2

/** The first letter of the first two words of [name], in capitals. */
fun initialsOf(name: String): String =
    name.trim().split(Regex("\\s+")).filter { it.isNotEmpty() }.take(INITIALS).joinToString("") { firstLetter(it) }.uppercase()

/** The first letter; one outside the usual alphabets can take two places. */
private fun firstLetter(word: String): String =
    if (word.first().isHighSurrogate()) word.take(2) else word.take(1)

/**
 * "inkwolf.ro/books" for "https://www.inkwolf.ro/books/", or null for an address the app won't
 * open: only web pages are links.
 */
fun websiteHost(address: String?): String? {
    val afterScheme = when {
        address == null -> return null
        address.startsWith("https://") -> address.removePrefix("https://")
        address.startsWith("http://") -> address.removePrefix("http://")
        else -> return null
    }
    return afterScheme.substringBefore('?').substringBefore('#').removePrefix("www.").trimEnd('/').ifEmpty { null }
}
