/*
 * The short form of a writer's own website (APPS-HUB-6; the
 * website's src/features/people/lib/websiteHost.ts).
 * Who calls it: WriterHead.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.writer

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
