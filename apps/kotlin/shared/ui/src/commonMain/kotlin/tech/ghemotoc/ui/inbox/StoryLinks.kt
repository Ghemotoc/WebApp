/*
 * Links to stories inside a message (S1-E16-23; the website's messages/lib/storyLinks).
 * Who calls it: ChatMessage, which draws a card for each.
 * What it calls next: routeForSitePath(). StoryLinksTest covers it.
 *
 * Only this site's own story addresses count. Any other address stays plain text, so nobody is
 * sent to a strange page with one tap.
 */
package tech.ghemotoc.ui.inbox

import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.routeForSitePath

/** A link to a story or one of its chapters. @property storySlug the story, for its title and length. */
data class StoryLink(val storySlug: String, val route: AppRoute)

/** The longest address a story can have. */
private const val LONGEST_ADDRESS = 110

private val storyAddress = Regex("^/s/([a-z0-9]+(?:-[a-z0-9]+)*)(?:/[a-z0-9]{8}(?:/p\\d{1,4}(?:-\\d{1,4})?)?)?$")

/** What people type after an address, which isn't part of it. */
private const val AFTER_AN_ADDRESS = ".,;:!?)]"

/** The story links in [text], each once, in the order they stand. @param site the site's own address. */
fun storyLinksIn(text: String, site: String): List<StoryLink> =
    text.split(Regex("\\s+")).mapNotNull { word -> storyLink(word.trimEnd { it in AFTER_AN_ADDRESS }, site) }.distinct()

/** [text] without a link that stands at its end: the card under the message says the same. */
fun withoutLastLink(text: String, site: String): String {
    val start = text.trimEnd().indexOfLast { it.isWhitespace() } + 1
    val lastWord = text.trimEnd().substring(start).trimEnd { it in AFTER_AN_ADDRESS }
    return if (storyLink(lastWord, site) == null) text else text.substring(0, start).trimEnd()
}

private fun storyLink(word: String, site: String): StoryLink? {
    if (!word.startsWith("$site/")) return null
    val path = word.removePrefix(site)
    if (path.length > LONGEST_ADDRESS) return null
    val slug = storyAddress.matchEntire(path)?.groupValues?.get(1) ?: return null
    return routeForSitePath(path)?.let { StoryLink(slug, it) }
}
