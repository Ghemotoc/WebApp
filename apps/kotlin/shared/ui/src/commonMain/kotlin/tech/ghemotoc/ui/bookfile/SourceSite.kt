/*
 * The name of the site a classic's text came from, for the publisher's page (S1-E16-32; Laura,
 * 27 Dec 2026: on paper nobody sees where a link goes; Kotlin port of the website's
 * src/features/classic-download/lib/sourceSite.ts).
 * contracts/rule-cases/book-file.json holds the cases that both pass.
 * Who calls it: ClassicFacts.kt, never for a source the file may not name.
 * What it calls next: nothing. The names are the sites' own, so they are the same in every language.
 */
package tech.ghemotoc.ui.bookfile

/** One site: its host, the start of the path where one host serves many projects, and its name. */
private class SourceSite(val host: String, val name: String, val pathStart: String = "/")

private val sourceSites = listOf(
    SourceSite("wikisource.org", "Wikisource"),
    SourceSite("wikipedia.org", "Wikipedia"),
    SourceSite("standardebooks.org", "Standard Ebooks"),
    SourceSite("github.com", "SuttaCentral", pathStart = "/suttacentral/"),
    SourceSite("github.com", "ELTeC", pathStart = "/cost-eltec"),
    SourceSite("zeno.org", "Zeno.org"),
    SourceSite("runeberg.org", "Project Runeberg"),
    SourceSite("kalliope.org", "Kalliope"),
    SourceSite("wolnelektury.pl", "Wolne Lektury"),
    SourceSite("aozora.gr.jp", "Aozora Bunko"),
    SourceSite("ilibrary.ru", "ilibrary.ru"),
    SourceSite("archive.org", "Internet Archive"),
    SourceSite("ebible.org", "eBible.org"),
    SourceSite("raw.githubusercontent.com", "eBible.org", pathStart = "/biblenlp/ebible"),
)

/** An address's host and path. */
private val address = Regex("^https?://([^/:?#]+)(?::\\d+)?([^?#]*)")

/** "Les Orages de la mer, Wikisource"; the title alone when it names the site already. */
fun sourceTitleWithSite(title: String, sourceUrl: String): String {
    val siteName = siteNameOf(sourceUrl)
    return if (siteName == null || title.contains(siteName, ignoreCase = true)) title else "$title, $siteName"
}

/** The site's name, the bare host for a site not on the list, or null for a broken link. */
private fun siteNameOf(sourceUrl: String): String? {
    val parts = address.find(sourceUrl.lowercase())?.groupValues ?: return null
    val host = parts[1]
    val path = parts[2].ifEmpty { "/" }
    // The host itself or a subdomain ("ro.wikisource.org"), and the right part of the site.
    val site = sourceSites.firstOrNull { (host == it.host || host.endsWith(".${it.host}")) && path.startsWith(it.pathStart) }
    return site?.name ?: host.removePrefix("www.")
}
