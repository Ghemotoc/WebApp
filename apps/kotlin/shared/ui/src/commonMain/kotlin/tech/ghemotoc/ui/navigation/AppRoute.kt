/*
 * The screens a member can open on top of a tab: a story, a chapter, a writer, a list, settings
 * (APPS-ANDROID-2; agreed with APPS Apple, 17 Dec 2026).
 * Who calls it: screens, through LocalAppNavigator.current.open(AppRoute...); the Android frame
 * (PhoneFrame) and the iPhone bridge, which push the route on their own native back stack.
 * What it calls next: nothing. RouteScreen() draws the screen for a route.
 *
 * Adding a screen (area builders): add a data class here with its key, one branch in fromKey()
 * and one branch in RouteScreen(). Never put a user ID in a route: writers are found by handle
 * (CLAUDE.md rule 15).
 */
package tech.ghemotoc.ui.navigation

import tech.ghemotoc.ui.atlas.AtlasPage
import tech.ghemotoc.ui.stories.StoryListKind

/**
 * One screen that opens on top of a tab.
 *
 * @property key a stable text form of the route, saved by the platforms' back stacks so the
 *   screen comes back after the app is closed in the background. [AppRoute.fromKey] reads it back.
 */
sealed interface AppRoute {
    val key: String

    /**
     * True for a screen that takes the whole phone: the frame hides its tab bar (boards B02, D05 and
     * H01 to H11). A screen that does so only for a while calls TakesWholeScreen().
     */
    val isFullScreen: Boolean get() = this is Chapter || this is ChapterEditor || this in formRoutes

    /** A story's page. @property storySlug the story's address, as get_story_page() takes it. */
    data class Story(val storySlug: String) : AppRoute {
        override val key: String get() = "$STORY/$storySlug"
    }

    /** A story's contents: every chapter. @property storySlug the story. */
    data class StoryContents(val storySlug: String) : AppRoute {
        override val key: String get() = "$STORY_CONTENTS/$storySlug"
    }

    /** One chapter in the reader. @property storySlug the story; @property chapterCode the chapter's code. */
    data class Chapter(val storySlug: String, val chapterCode: String) : AppRoute {
        override val key: String get() = "$CHAPTER/$storySlug/$chapterCode"
    }

    /** A writer's public profile. @property handle the writer's username, never their user ID. */
    data class Writer(val handle: String) : AppRoute {
        override val key: String get() = "$WRITER/$handle"
    }

    /** A writer's public bookshelves. @property handle the writer's username. */
    data class WriterShelves(val handle: String) : AppRoute {
        override val key: String get() = "$WRITER_SHELVES/$handle"
    }

    /**
     * One whole list of stories.
     *
     * @property kind which list; @property listKey the category, the tag or the writer, for those lists;
     * @property language only this language, or null for the list's own rule.
     */
    data class StoryList(val kind: StoryListKind, val listKey: String? = null, val language: String? = null) : AppRoute {
        override val key: String
            get() = listOfNotNull(STORY_LIST, kind.key, language ?: NO_LANGUAGE, listKey?.let(::escaped)).joinToString("/")
    }

    /** Browse: picks, kinds of writing and trending stories. */
    data object Browse : AppRoute {
        override val key: String get() = BROWSE
    }

    /** The classics, shelf by shelf. */
    data object Classics : AppRoute {
        override val key: String get() = CLASSICS
    }

    /** Search. Android opens it from Home; on iPhone it is a tab of its own. */
    data object Search : AppRoute {
        override val key: String get() = SEARCH
    }

    /** The member's settings. */
    data object Settings : AppRoute {
        override val key: String get() = SETTINGS
    }

    /** One page of Settings. @property page which one. */
    data class SettingsPart(val page: SettingsPage) : AppRoute {
        override val key: String get() = "$SETTINGS/${page.pageName}"
    }

    /** Log in. */
    data object LogIn : AppRoute {
        override val key: String get() = LOG_IN
    }

    /** Join free. */
    data object Join : AppRoute {
        override val key: String get() = JOIN
    }

    /** The username and date of birth a Google or Apple account still owes. */
    data object FinishJoining : AppRoute {
        override val key: String get() = FINISH_JOINING
    }

    /** The age check, for the countries whose law asks for one (H09). */
    data object AgeCheck : AppRoute {
        override val key: String get() = AGE_CHECK
    }

    /** Ask a parent or guardian (H11). */
    data object AskParent : AppRoute {
        override val key: String get() = ASK_PARENT
    }

    /** One bookshelf (C02). @property shelfId the shelf's ID, as reading_list() takes it. */
    data class Shelf(val shelfId: String) : AppRoute {
        override val key: String get() = "$SHELF/$shelfId"
    }

    /** Edit shelf (X20). @property shelfId the shelf's ID. */
    data class EditShelf(val shelfId: String) : AppRoute {
        override val key: String get() = "$EDIT_SHELF/$shelfId"
    }

    /** A Library list that fills by itself. @property listName "reading", "saved" or "finished". */
    data class LibraryList(val listName: String) : AppRoute {
        override val key: String get() = "$LIBRARY_LIST/$listName"
    }

    /** The writers, stories, genres and tags the member follows. */
    data object Following : AppRoute {
        override val key: String get() = FOLLOWING
    }

    /** One of the member's own stories, with its chapters to write in. @property storySlug the story. */
    data class StoryChapters(val storySlug: String) : AppRoute {
        override val key: String get() = "$STORY_CHAPTERS/$storySlug"
    }

    /** The chapter editor. @property chapterCode the member's own chapter. */
    data class ChapterEditor(val chapterCode: String) : AppRoute {
        override val key: String get() = "$CHAPTER_EDITOR/$chapterCode"
    }

    /**
     * A page of a story's Atlas, for its writer.
     *
     * @property storySlug the story; @property page which page; @property itemId the character, the
     * entry or the section it is about, for pages that need one.
     */
    data class Atlas(val storySlug: String, val page: AtlasPage = AtlasPage.Home, val itemId: String? = null) : AppRoute {
        override val key: String get() = listOfNotNull(ATLAS, storySlug, page.pageName, itemId).joinToString("/")
    }

    /**
     * What a writer shares of a story's Atlas, for readers.
     *
     * @property storySlug the story; @property itemId one character or entry, or null for the whole.
     */
    data class StoryWorld(val storySlug: String, val itemId: String? = null) : AppRoute {
        override val key: String get() = listOfNotNull(STORY_WORLD, storySlug, itemId).joinToString("/")
    }

    /** The series one of the member's stories is in, or a new one. @property storySlug the story. */
    data class StorySeries(val storySlug: String) : AppRoute {
        override val key: String get() = "$STORY_SERIES/$storySlug"
    }

    /** The help pages about one thing. @property topic the name of the section, as the help pages have it. */
    data class HelpTopic(val topic: String) : AppRoute {
        override val key: String get() = "$HELP_TOPIC/${escaped(topic)}"
    }

    /** One help page or question. @property entryKey its key in the database. */
    data class HelpPage(val entryKey: String) : AppRoute {
        override val key: String get() = "$HELP_PAGE/${escaped(entryKey)}"
    }

    /** One request to support, with its messages. @property number the number the member sees. */
    data class SupportRequest(val number: Int) : AppRoute {
        override val key: String get() = "$SUPPORT_REQUEST/$number"
    }

    /** A legal page. @property slug which one, such as "terms". */
    data class LegalDocument(val slug: String) : AppRoute {
        override val key: String get() = "$LEGAL_DOCUMENT/$slug"
    }

    companion object {
        private const val STORY = "story"
        private const val STORY_CONTENTS = "story-contents"
        private const val CHAPTER = "chapter"
        private const val WRITER = "writer"
        private const val WRITER_SHELVES = "writer-shelves"
        private const val STORY_LIST = "stories"
        private const val BROWSE = "browse"
        private const val CLASSICS = "classics"
        private const val SEARCH = "search"
        private const val SETTINGS = "settings"
        private const val LOG_IN = "log-in"
        private const val JOIN = "join"
        private const val FINISH_JOINING = "finish-joining"
        private const val AGE_CHECK = "age-check"
        private const val ASK_PARENT = "ask-parent"
        private const val SHELF = "shelf"
        private const val EDIT_SHELF = "edit-shelf"
        private const val LIBRARY_LIST = "library-list"
        private const val FOLLOWING = "following"
        private const val STORY_CHAPTERS = "story-chapters"
        private const val CHAPTER_EDITOR = "chapter-editor"
        private const val ATLAS = "atlas"
        private const val STORY_WORLD = "story-world"
        private const val STORY_SERIES = "story-series"
        private const val HELP_TOPIC = "help-topic"
        private const val HELP_PAGE = "help-page"
        private const val SUPPORT_REQUEST = "support-request"
        private const val LEGAL_DOCUMENT = "legal"

        /** The routes that are one word. */
        private val plainRoutes: Map<String, AppRoute> by lazy {
            listOf(Browse, Classics, Search, Settings, Following).plus(formRoutes).associateBy { it.key }
        }

        /** The short forms around an account; nothing else is on screen beside them. */
        private val formRoutes: Set<AppRoute> by lazy { setOf(LogIn, Join, FinishJoining, AgeCheck, AskParent) }

        /** Stands where a list's language would, when it has none. */
        private const val NO_LANGUAGE = "-"

        /** A tag can hold a "/", which would split the key in the wrong place. */
        private fun escaped(text: String): String = text.replace("%", "%25").replace("/", "%2F")

        /** The text [escaped] was given. */
        private fun unescaped(text: String): String = text.replace("%2F", "/").replace("%25", "%")

        /**
         * Rebuilds a route from its [AppRoute.key].
         *
         * @param key a key made by a route's `key`.
         * @return the route, or null when the key is unknown or incomplete (an old saved state
         *   from an earlier version of the app, for example). The caller then shows the tab's root.
         */
        fun fromKey(key: String): AppRoute? {
            // Step 1: split "kind/part/part" into its kind and the parts after it.
            val parts = key.split('/')
            val kind = parts.first()
            val values = parts.drop(1)

            // Step 2: each kind needs exactly its own number of non-empty parts.
            if (values.any { it.isEmpty() }) return null
            return when {
                values.isEmpty() -> plainRoutes[kind]
                values.size == 1 -> routeWithOnePart(kind, values[0])
                kind == CHAPTER && values.size == 2 -> Chapter(storySlug = values[0], chapterCode = values[1])
                kind == ATLAS && values.size in 2..3 -> atlasPage(values)
                kind == STORY_WORLD && values.size == 2 -> StoryWorld(storySlug = values[0], itemId = values[1])
                kind == STORY_LIST && values.size in 2..3 -> storyList(values)
                else -> null
            }
        }

        /** The routes made of their kind and one part. */
        private fun routeWithOnePart(kind: String, value: String): AppRoute? = when (kind) {
            STORY -> Story(storySlug = value)
            STORY_CONTENTS -> StoryContents(storySlug = value)
            WRITER -> Writer(handle = value)
            WRITER_SHELVES -> WriterShelves(handle = value)
            SHELF -> Shelf(shelfId = value)
            EDIT_SHELF -> EditShelf(shelfId = value)
            LIBRARY_LIST -> LibraryList(listName = value)
            STORY_CHAPTERS -> StoryChapters(storySlug = value)
            CHAPTER_EDITOR -> ChapterEditor(chapterCode = value)
            STORY_WORLD -> StoryWorld(storySlug = value)
            STORY_SERIES -> StorySeries(storySlug = value)
            HELP_TOPIC -> HelpTopic(topic = unescaped(value))
            HELP_PAGE -> HelpPage(entryKey = unescaped(value))
            SUPPORT_REQUEST -> value.toIntOrNull()?.let { SupportRequest(number = it) }
            LEGAL_DOCUMENT -> LegalDocument(slug = value)
            SETTINGS -> SettingsPage.named(value)?.let { SettingsPart(it) }
            else -> null
        }

        /** The Atlas page with its [values]: the story, the page and, for some, an ID. */
        private fun atlasPage(values: List<String>): AppRoute? =
            AtlasPage.named(values[1])?.let { Atlas(values[0], it, values.getOrNull(2)) }

        /** The list with its [values]: kind, language and, for some, a key. */
        private fun storyList(values: List<String>): AppRoute? {
            val kind = StoryListKind.fromKey(values[0]) ?: return null
            return StoryList(kind, values.getOrNull(2)?.let(::unescaped), values[1].takeUnless { it == NO_LANGUAGE })
        }
    }
}
