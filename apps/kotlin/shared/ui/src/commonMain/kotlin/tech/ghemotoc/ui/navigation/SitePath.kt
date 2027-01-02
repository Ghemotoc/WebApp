/*
 * Which screen of the app shows a page of the website (S1-E16-23).
 * Who calls it: the Inbox, for what a notification is about and for links in chats.
 * What it calls next: nothing. SitePathTest covers it.
 *
 * A page the app doesn't have yet opens in the browser, so no link leads nowhere.
 */
package tech.ghemotoc.ui.navigation

import tech.ghemotoc.data.NamesKind
import tech.ghemotoc.ui.library.OwnList
import tech.ghemotoc.ui.prompts.WritingKind
import tech.ghemotoc.ui.prompts.promptNumberOf
import tech.ghemotoc.ui.prompts.topicsOfKind

/** A chapter's address may name a passage, "/p12" or "/p12-15"; the app opens the chapter. */
private const val STORY_PARTS = 2
private const val CHAPTER_PARTS = 3
private const val PASSAGE_PARTS = 4

/** "/forums/writing-help/12". */
private const val THREAD_PARTS = 3

/** "/spaces/class-8b/stories". */
private const val SPACE_PARTS = 3

/** "/guides/start/how-to-start-a-story". */
private const val GUIDE_PARTS = 3

/** "/prompts/stories/fantasy". */
private const val TOPIC_PARTS = 3

/** "/character-names/swedish/t", and "/2" after it for a letter with many names. */
private const val LETTER_PARTS = 3

/** "/write/s/the-salt-mine-choir/settings". */
private const val SETTINGS_PARTS = 4

/** "/write/stats/<story>" has three parts at most. */
private const val STATS_PARTS = 3

/** Stands where an area would in the address of a guide's author. */
private const val GUIDE_AUTHORS = "authors"

/** Stands before a comment's ID in a link to it. */
private const val COMMENT_PLACE = "comment-"

/** Pages of the website whose address looks like a space's. */
private val SPACE_PAGES = setOf("new", "join")

/**
 * The app's screen for a page of the website.
 *
 * @param path the address without the site, such as "/s/the-salt-mine-choir".
 * @return null when the app has no such page, or not the part of it that is meant.
 */
fun routeForSitePath(path: String): AppRoute? {
    val page = path.substringBefore('#').substringBefore('?')
    val place = path.substringAfter('#', missingDelimiterValue = "")
    val parts = page.trim('/').split('/')
    return when (parts.first()) {
        // A place the app can't show inside a chapter, such as "#paragraph-4", still opens the chapter.
        "s" -> commentRoute(parts, place) ?: storyRoute(parts)
        "u" -> parts.getOrNull(1)?.takeIf { parts.size == 2 }?.let { AppRoute.Writer(it) }
        "authors" -> parts.getOrNull(1)?.takeIf { parts.size == 2 }?.let { AppRoute.Author(it) }
        "series" -> parts.getOrNull(1)?.takeIf { parts.size == 2 }?.let { AppRoute.Series(it) }
        "discover" -> AppRoute.Browse.takeIf { parts.size == 1 && place.isEmpty() }
        "forums" -> forumRoute(parts, path.substringBefore('#'))
        "spaces" -> spaceRoute(parts)
        "class" -> AppRoute.JoinClass(parts.getOrNull(1)).takeIf { parts.size <= 2 }
        "certificates" -> certificateRoute(parts)
        "prompts" -> promptRoute(parts, place)
        "character-names" -> namesRoute(NamesKind.First, parts)
        "character-last-names" -> namesRoute(NamesKind.Last, parts)
        "guides" -> guideRoute(parts)
        "inbox" -> inboxRoute(path.substringBefore('#')).takeIf { parts.size == 1 }
        // "/my-reports#S-000123" names one decision.
        "my-reports" -> reportsRoute(place).takeIf { parts.size == 1 }
        // The reading reminder's page. The library itself is a tab, so its list of started stories opens.
        "library" -> AppRoute.LibraryList(OwnList.Reading.key).takeIf { parts.size == 1 }
        "setup" -> AppRoute.FirstChoices.takeIf { parts.size == 1 }
        "age-check" -> AppRoute.AgeCheck.takeIf { parts.size == 1 }
        "parent-consent" -> AppRoute.AskParent.takeIf { parts.size == 1 }
        "finish-account" -> AppRoute.FinishAccount.takeIf { parts.size == 1 }
        "write" -> writeRoute(parts)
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

/** A chapter's comments at the one "#comment-<ID>" names, or null when [place] names no comment. */
private fun commentRoute(parts: List<String>, place: String): AppRoute? {
    val commentId = place.removePrefix(COMMENT_PLACE)
    if (parts.size != CHAPTER_PARTS || commentId == place || commentId.isEmpty()) return null
    return AppRoute.ChapterComments(parts[1], parts[2], commentId)
}

/** Together, a forum, or a thread at the post its "?post=12" names. */
private fun forumRoute(parts: List<String>, path: String): AppRoute? = when (parts.size) {
    1 -> AppRoute.Together
    2 -> AppRoute.Forum(parts[1])
    THREAD_PARTS -> parts[2].toLongOrNull()?.let { number ->
        val post = path.substringAfter("?post=", "").substringBefore('&').toIntOrNull()
        AppRoute.Thread(number, post)
    }
    else -> null
}

/** Story stats, or a story's settings or languages; the app opens the other pages for writers from Write. */
private fun writeRoute(parts: List<String>): AppRoute? {
    if (parts.size == 2 && parts[1] == "comments") return AppRoute.ReaderComments
    if (parts.getOrNull(1) == "stats" && parts.size <= STATS_PARTS) return AppRoute.StoryStats(parts.getOrNull(2))
    if (parts.size != SETTINGS_PARTS || parts[1] != "s") return null
    return when (parts.last()) {
        "settings" -> AppRoute.StorySettings(parts[2])
        "languages" -> AppRoute.StoryLanguages(parts[2])
        else -> null
    }
}

/**
 * The library of prompts, a list of it, one prompt, or the weekly prompts (pageOfOnePart() in src/lib/promptLibrary.ts).
 *
 * @param place "/prompts#<ID>" names one weekly prompt: a link from before the library stood there.
 */
private fun promptRoute(parts: List<String>, place: String): AppRoute? {
    val kind = WritingKind.entries.firstOrNull { it.address == parts.getOrNull(1) }
    return when (parts.size) {
        1 -> if (place.isEmpty()) AppRoute.Prompts else AppRoute.EarlierPrompts(place)
        2 -> when {
            parts[1] == "earlier" -> AppRoute.EarlierPrompts()
            kind != null -> AppRoute.PromptList(kind)
            else -> promptNumberOf(parts[1])?.let { AppRoute.LibraryPrompt(it) }
        }
        TOPIC_PARTS -> kind?.takeIf { parts[2] in topicsOfKind.getValue(it) }?.let { AppRoute.PromptList(it, parts[2]) }
        else -> null
    }
}

/** The names, those of one language, or those with one letter; the later parts of a long letter open at its start. */
private fun namesRoute(kind: NamesKind, parts: List<String>): AppRoute? = when (parts.size) {
    1, 2 -> AppRoute.CharacterNames(kind, parts.getOrNull(1))
    LETTER_PARTS, LETTER_PARTS + 1 -> AppRoute.NamesByLetter(kind, parts[1], parts[2])
    else -> null
}

/** The guides or one of them; an area's page and an author's are on the website. */
private fun guideRoute(parts: List<String>): AppRoute? = when (parts.size) {
    1 -> AppRoute.Guides
    GUIDE_PARTS -> AppRoute.Guide(parts[2]).takeUnless { parts[1] == GUIDE_AUTHORS }
    else -> null
}

/** The spaces or one of them; their settings and member lists are on the website. */
private fun spaceRoute(parts: List<String>): AppRoute? = when (parts.size) {
    1 -> AppRoute.Spaces
    2 -> AppRoute.Space(parts[1]).takeUnless { parts[1] in SPACE_PAGES }
    SPACE_PARTS -> AppRoute.ClassStories(parts[1]).takeIf { parts[2] == "stories" }
    else -> null
}

/** The certificates or one of them; checking someone's code is on the website. */
private fun certificateRoute(parts: List<String>): AppRoute? = when (parts.size) {
    1 -> AppRoute.Certificates
    2 -> AppRoute.Certificate(parts[1])
    else -> null
}

/** A message from the team when "?note=<ID>" names its notification (S1-E10-41); the Inbox for anything else. */
private fun inboxRoute(path: String): AppRoute {
    val noteId = path.substringAfter("?note=", "").substringBefore('&')
    return if (noteId.isEmpty()) AppRoute.Inbox else AppRoute.TeamMessage(noteId)
}

/** One decision when the link names it ("S-000123"); the page with both lists for anything else. */
private fun reportsRoute(place: String): AppRoute =
    if (place.startsWith("S-")) AppRoute.Decision(place) else AppRoute.SettingsPart(SettingsPage.ReportsAndDecisions)

/** Settings, or the page of the app that holds the part [place] names; the other parts are on the website. */
private fun settingsRoute(place: String): AppRoute? = when (place) {
    "" -> AppRoute.Settings
    "privacy" -> AppRoute.SettingsPart(SettingsPage.Privacy)
    "ways-to-log-in" -> AppRoute.SettingsPart(SettingsPage.EmailAndSignIn)
    "writing-days" -> AppRoute.WritingDays
    "reading-days" -> AppRoute.ReadingDays
    "download-my-data" -> AppRoute.SettingsPart(SettingsPage.DownloadData)
    "data-requests" -> AppRoute.SettingsPart(SettingsPage.DataRequests)
    else -> null
}
