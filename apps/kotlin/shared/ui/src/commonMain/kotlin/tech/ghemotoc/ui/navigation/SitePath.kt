/*
 * Which screen of the app shows a page of the website (S1-E16-23).
 * Who calls it: the Inbox, for what a notification is about and for links in chats.
 * What it calls next: nothing. SitePathTest covers it.
 *
 * A page the app doesn't have yet opens in the browser, so no link leads nowhere.
 */
package tech.ghemotoc.ui.navigation



/** A chapter's address may name a passage, "/p12" or "/p12-15"; the app opens the chapter. */
private const val STORY_PARTS = 2
private const val CHAPTER_PARTS = 3
private const val PASSAGE_PARTS = 4

/**
 * The app's screen for a page of the website.
 *
 * @param path the address without the site, such as "/s/the-salt-mine-choir".
 * @return null when the app has no such page, or not the part of it that is meant.
 */
fun routeForSitePath(path: String): AppRoute? {
    val page = path.substringBefore('#')
    val place = path.substringAfter('#', missingDelimiterValue = "")
    val parts = page.trim('/').split('/')
    return when (parts.first()) {
        // The app's reader has no comments yet, so a link to one goes to the website.
        "s" -> if (place.isEmpty()) storyRoute(parts) else null
        "u" -> parts.getOrNull(1)?.takeIf { parts.size == 2 }?.let { AppRoute.Writer(it) }
        "discover" -> AppRoute.Browse.takeIf { parts.size == 1 && place.isEmpty() }
        "settings" -> settingsRoute(place).takeIf { parts.size == 1 }
        else -> null
    }
}

/** A story or one of its chapters. */
private fun storyRoute(parts: List<String>): AppRoute? = when (parts.size) {
    STORY_PARTS -> AppRoute.Story(parts[1])
    CHAPTER_PARTS, PASSAGE_PARTS -> AppRoute.Chapter(parts[1], parts[2])
    else -> null
}

/** Settings, or the one of its pages the app has under the same name. */
private fun settingsRoute(place: String): AppRoute? = when (place) {
    "" -> AppRoute.Settings
    "privacy" -> AppRoute.SettingsPart(SettingsPage.Privacy)
    else -> null
}
