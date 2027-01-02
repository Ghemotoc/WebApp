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

import tech.ghemotoc.data.NamesKind
import tech.ghemotoc.ui.atlas.AtlasPage
import tech.ghemotoc.ui.prompts.WritingKind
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
     * True for a screen that takes the whole phone: the frame hides its tab bar (boards B02, E13, F05,
     * A13, D05 and H01 to H11). A screen that does so only for a while calls TakesWholeScreen().
     */
    val isFullScreen: Boolean
        get() = when (this) {
            is Chapter, is ChapterComments, is Chat, is Thread, is Guide, is ChapterEditor, is TranslateChapter -> true
            else -> this in formRoutes
        }

    /** True for a screen that opens before anyone is signed in. */
    val isWayIn: Boolean get() = this == LogIn || this == Join || this == FinishJoining

    /** True for a screen that has no menu beside it on a tablet: a page to read, and the ways in (boards B02, A13 and H01). */
    val hidesSideMenu: Boolean get() = this is Chapter || this is Guide || isWayIn

    /** A story's page. @property storySlug the story's address, as get_story_page() takes it. */
    data class Story(val storySlug: String) : AppRoute {
        override val key: String get() = "$STORY/$storySlug"
    }

    /** A story's contents: every chapter. @property storySlug the story. */
    data class StoryContents(val storySlug: String) : AppRoute {
        override val key: String get() = "$STORY_CONTENTS/$storySlug"
    }

    /**
     * One chapter in the reader.
     *
     * @property storySlug the story; @property chapterCode the chapter's code.
     * @property atPlace true after Continue: the chapter opens where the reader stopped, as the website's
     *   address with "#resume" does. Anywhere else it opens at its start and offers the place.
     */
    data class Chapter(val storySlug: String, val chapterCode: String, val atPlace: Boolean = false) : AppRoute {
        override val key: String get() = "$CHAPTER/$storySlug/$chapterCode" + if (atPlace) "/$AT_PLACE" else ""
    }

    /** A chapter's comments. @property commentId the comment to open at, or null for the top. */
    data class ChapterComments(val storySlug: String, val chapterCode: String, val commentId: String? = null) : AppRoute {
        override val key: String get() = listOfNotNull(CHAPTER_COMMENTS, storySlug, chapterCode, commentId).joinToString("/")
    }

    /** A writer's public profile. @property handle the writer's username, never their user ID. */
    data class Writer(val handle: String) : AppRoute {
        override val key: String get() = "$WRITER/$handle"
    }

    /** A classic writer's page (S1-E16-111). @property slug the writer's address name on the website. */
    data class Author(val slug: String) : AppRoute {
        override val key: String get() = "$AUTHOR/$slug"
    }

    /** A writer's public bookshelves. @property handle the writer's username. */
    data class WriterShelves(val handle: String) : AppRoute {
        override val key: String get() = "$WRITER_SHELVES/$handle"
    }

    /**
     * One whole list of stories.
     *
     * @property kind which list; @property listKey the category, the tag or the writer, for those lists;
     * @property language only this language, or null for the list's own rule;
     * @property mood only stories with this mood, or null for all.
     */
    data class StoryList(
        val kind: StoryListKind,
        val listKey: String? = null,
        val language: String? = null,
        val mood: String? = null,
    ) : AppRoute {
        override val key: String
            get() = listOfNotNull(STORY_LIST, kind.address, language ?: NO_LANGUAGE, listKey?.let(::escaped), mood?.let(::escaped))
                .joinToString("/")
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

    /** The date of birth or the confirmed email that is missing before posting (layout of H04). */
    data object FinishAccount : AppRoute {
        override val key: String get() = FINISH_ACCOUNT
    }

    /** The first choices after joining: language, likes and, under 18, staying safe. */
    data object FirstChoices : AppRoute {
        override val key: String get() = FIRST_CHOICES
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

    /** The Inbox: notifications and chats. */
    data object Inbox : AppRoute {
        override val key: String get() = INBOX
    }

    /** First messages from people the member doesn't follow. */
    data object MessageRequests : AppRoute {
        override val key: String get() = MESSAGE_REQUESTS
    }

    /** A message from the team (S1-E16-69). @property noteId the notification it came with. */
    data class TeamMessage(val noteId: String) : AppRoute {
        override val key: String get() = "$TEAM_MESSAGE/$noteId"
    }

    /** One chat. @property handle the other person's username. */
    data class Chat(val handle: String) : AppRoute {
        override val key: String get() = "$CHAT/$handle"
    }

    /** Together: what is new, the forums and the member's spaces. */
    data object Together : AppRoute {
        override val key: String get() = TOGETHER
    }

    /** Search in the forums. @property forumSlug only this forum, or null for each one. */
    data class ForumSearch(val forumSlug: String? = null) : AppRoute {
        override val key: String get() = listOfNotNull(FORUM_SEARCH, forumSlug).joinToString("/")
    }

    /** One forum's threads. @property slug the forum's address. */
    data class Forum(val slug: String) : AppRoute {
        override val key: String get() = "$FORUM/$slug"
    }

    /** One thread. @property number its number; @property post the post to open at, or null for the first new one. */
    data class Thread(val number: Long, val post: Int? = null) : AppRoute {
        override val key: String get() = listOfNotNull(THREAD, number, post).joinToString("/")
    }

    /** The member's spaces and the ones to join. */
    data object Spaces : AppRoute {
        override val key: String get() = SPACES
    }

    /** Search in the spaces. */
    data object SpaceSearch : AppRoute {
        override val key: String get() = SPACE_SEARCH
    }

    /** One space. @property slug the space's address. */
    data class Space(val slug: String) : AppRoute {
        override val key: String get() = "$SPACE/$slug"
    }

    /** Join a class. @property code the code of a link, or null to type one. */
    data class JoinClass(val code: String? = null) : AppRoute {
        override val key: String get() = listOfNotNull(JOIN_CLASS, code).joinToString("/")
    }

    /** The stories only a class reads. @property slug the class's address. */
    data class ClassStories(val slug: String) : AppRoute {
        override val key: String get() = "$CLASS_STORIES/$slug"
    }

    /** The member's certificates. */
    data object Certificates : AppRoute {
        override val key: String get() = CERTIFICATES
    }

    /** One certificate. @property id the certificate's ID, as my_certificates() lists it. */
    data class Certificate(val id: String) : AppRoute {
        override val key: String get() = "$CERTIFICATE/$id"
    }

    /** Writing prompts: one by chance, the one of this week and the library (S1-E16-83). */
    data object Prompts : AppRoute {
        override val key: String get() = PROMPTS
    }

    /**
     * The weekly prompts with the stories written from them.
     *
     * @property promptId the prompt to open on, as a story's tag names it, or null for the page's start.
     */
    data class EarlierPrompts(val promptId: String? = null) : AppRoute {
        override val key: String get() = listOfNotNull(EARLIER_PROMPTS, promptId).joinToString("/")
    }

    /** The prompts of a kind. @property topic the topic to open on, such as "sci-fi", or null for any. */
    data class PromptList(val kind: WritingKind, val topic: String? = null) : AppRoute {
        override val key: String get() = listOfNotNull(PROMPT_LIST, kind.key, topic).joinToString("/")
    }

    /** One prompt of the library. @property number its number on the website. */
    data class LibraryPrompt(val number: Int) : AppRoute {
        override val key: String get() = "$LIBRARY_PROMPT/$number"
    }

    /** Names for characters. @property kind first or last names; @property languageSlug such as "swedish", or null for any. */
    data class CharacterNames(val kind: NamesKind = NamesKind.First, val languageSlug: String? = null) : AppRoute {
        override val key: String get() = listOfNotNull(CHARACTER_NAMES, kind.key, languageSlug).joinToString("/")
    }

    /** The names with one letter. @property letter as the website's address writes it, such as "t" or "a-ring". */
    data class NamesByLetter(val kind: NamesKind, val languageSlug: String, val letter: String) : AppRoute {
        override val key: String get() = "$NAMES_BY_LETTER/${kind.key}/$languageSlug/$letter"
    }

    /** Search names by meaning. The word is never part of the route: nobody keeps it. */
    data class NameSearch(val kind: NamesKind, val languageSlug: String? = null) : AppRoute {
        override val key: String get() = listOfNotNull(NAME_SEARCH, kind.key, languageSlug).joinToString("/")
    }

    /** The writing guides. */
    data object Guides : AppRoute {
        override val key: String get() = GUIDES
    }

    /** One writing guide. @property guideKey its address, as published_guides() lists it. */
    data class Guide(val guideKey: String) : AppRoute {
        override val key: String get() = "$GUIDE/$guideKey"
    }

    /** One of the member's own stories, with its chapters to write in. @property storySlug the story. */
    data class StoryChapters(val storySlug: String) : AppRoute {
        override val key: String get() = "$STORY_CHAPTERS/$storySlug"
    }

    /** The settings of one of the member's own stories. @property storySlug the story. */
    data class StorySettings(val storySlug: String) : AppRoute {
        override val key: String get() = "$STORY_SETTINGS/$storySlug"
    }

    /** The languages of one of the member's own stories. @property storySlug the original's address. */
    data class StoryLanguages(val storySlug: String) : AppRoute {
        override val key: String get() = "$STORY_LANGUAGES/$storySlug"
    }

    /** The chapters of a story in one other language. @property editionSlug that language's own address. */
    data class TranslationChapters(val editionSlug: String) : AppRoute {
        override val key: String get() = "$TRANSLATION_CHAPTERS/$editionSlug"
    }

    /** A chapter being translated beside its original. @property chapterCode the translation's code. */
    data class TranslateChapter(val chapterCode: String) : AppRoute {
        override val key: String get() = "$TRANSLATE_CHAPTER/$chapterCode"
    }

    /** The earlier versions of one of the member's own chapters. @property chapterCode the chapter. */
    data class ChapterHistory(val chapterCode: String) : AppRoute {
        override val key: String get() = "$CHAPTER_HISTORY/$chapterCode"
    }

    /** The numbers of the member's own stories. @property storySlug the story to open on, or null for every story. */
    data class StoryStats(val storySlug: String? = null) : AppRoute {
        override val key: String get() = listOfNotNull(STORY_STATS, storySlug).joinToString("/")
    }

    /** Every comment readers wrote under the member's own chapters. */
    data object ReaderComments : AppRoute {
        override val key: String get() = READER_COMMENTS
    }

    /** This week's writing days, the words of the month and the member's own target (S1-E16-103). */
    data object WritingDays : AppRoute {
        override val key: String get() = WRITING_DAYS
    }

    /** Reading days, their reminder and the reading goal (S1-E16-109). */
    data object ReadingDays : AppRoute {
        override val key: String get() = READING_DAYS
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

    /** A series as its readers see it. @property seriesSlug the series' address. */
    data class Series(val seriesSlug: String) : AppRoute {
        override val key: String get() = "$SERIES/$seriesSlug"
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

    /** One decision of the moderators about the member. @property reference its name, such as "S-000123". */
    data class Decision(val reference: String) : AppRoute {
        override val key: String get() = "$DECISION/$reference"
    }

    /** One report the member sent. @property reference its name, such as "R-000031". */
    data class SentReport(val reference: String) : AppRoute {
        override val key: String get() = "$SENT_REPORT/$reference"
    }

    /** A legal page. @property slug which one, such as "terms". */
    data class LegalDocument(val slug: String) : AppRoute {
        override val key: String get() = "$LEGAL_DOCUMENT/$slug"
    }

    companion object {
        private const val STORY = "story"
        private const val STORY_CONTENTS = "story-contents"
        private const val CHAPTER = "chapter"

        /** Ends the key of a chapter that opens where the reader stopped. */
        private const val AT_PLACE = "resume"
        private const val WRITER = "writer"
        private const val AUTHOR = "author"
        private const val WRITER_SHELVES = "writer-shelves"
        private const val STORY_LIST = "stories"
        private const val BROWSE = "browse"
        private const val CLASSICS = "classics"
        private const val SEARCH = "search"
        private const val SETTINGS = "settings"
        private const val LOG_IN = "log-in"
        private const val JOIN = "join"
        private const val FINISH_JOINING = "finish-joining"
        private const val FINISH_ACCOUNT = "finish-account"
        private const val FIRST_CHOICES = "first-choices"
        private const val AGE_CHECK = "age-check"
        private const val ASK_PARENT = "ask-parent"
        private const val SHELF = "shelf"
        private const val EDIT_SHELF = "edit-shelf"
        private const val LIBRARY_LIST = "library-list"
        private const val FOLLOWING = "following"
        private const val INBOX = "inbox"
        private const val MESSAGE_REQUESTS = "message-requests"
        private const val CHAT = "chat"
        private const val TOGETHER = "together"
        private const val FORUM_SEARCH = "forum-search"
        private const val FORUM = "forum"
        private const val CHAPTER_COMMENTS = "chapter-comments"
        private const val THREAD = "thread"
        private const val SPACES = "spaces"
        private const val SPACE_SEARCH = "space-search"
        private const val SPACE = "space"
        private const val JOIN_CLASS = "join-class"
        private const val CLASS_STORIES = "class-stories"
        private const val CERTIFICATES = "certificates"
        private const val CERTIFICATE = "certificate"
        private const val PROMPTS = "prompts"
        private const val EARLIER_PROMPTS = "earlier-prompts"
        private const val PROMPT_LIST = "prompt-list"
        private const val LIBRARY_PROMPT = "library-prompt"
        private const val CHARACTER_NAMES = "character-names"
        private const val NAMES_BY_LETTER = "names-by-letter"
        private const val NAME_SEARCH = "name-search"
        private const val GUIDES = "guides"
        private const val GUIDE = "guide"
        private const val STORY_CHAPTERS = "story-chapters"
        private const val STORY_SETTINGS = "story-settings"
        private const val STORY_STATS = "story-stats"
        private const val READER_COMMENTS = "reader-comments"
        private const val WRITING_DAYS = "writing-days"
        private const val READING_DAYS = "reading-days"
        private const val CHAPTER_EDITOR = "chapter-editor"
        private const val STORY_LANGUAGES = "story-languages"
        private const val TRANSLATION_CHAPTERS = "translation-chapters"
        private const val TRANSLATE_CHAPTER = "translate-chapter"
        private const val CHAPTER_HISTORY = "chapter-history"
        private const val ATLAS = "atlas"
        private const val STORY_WORLD = "story-world"
        private const val STORY_SERIES = "story-series"
        private const val SERIES = "series"
        private const val HELP_TOPIC = "help-topic"
        private const val HELP_PAGE = "help-page"
        private const val SUPPORT_REQUEST = "support-request"
        private const val DECISION = "decision"
        private const val SENT_REPORT = "sent-report"
        private const val TEAM_MESSAGE = "team-message"
        private const val LEGAL_DOCUMENT = "legal"

        /** The routes that are one word. */
        private val plainRoutes: Map<String, AppRoute> by lazy {
            listOf(
                Browse, Classics, Search, Settings, Following, Inbox, MessageRequests, Together, ForumSearch(),
                Spaces, SpaceSearch, JoinClass(), Certificates, Prompts, EarlierPrompts(), Guides, StoryStats(),
                ReaderComments, WritingDays, ReadingDays,
            ).plus(formRoutes).associateBy { it.key }
        }

        /** The short forms around an account; nothing else is on screen beside them. */
        private val formRoutes: Set<AppRoute> by lazy { setOf(LogIn, Join, FinishJoining, FinishAccount, FirstChoices, AgeCheck, AskParent) }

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
                kind == CHAPTER && values.size == 3 && values[2] == AT_PLACE -> Chapter(values[0], values[1], atPlace = true)
                kind == CHAPTER_COMMENTS && values.size in 2..3 -> ChapterComments(values[0], values[1], values.getOrNull(2))
                kind == THREAD && values.size == 2 -> thread(values[0], values[1])
                kind == ATLAS && values.size in 2..3 -> atlasPage(values)
                kind == STORY_WORLD && values.size == 2 -> StoryWorld(storySlug = values[0], itemId = values[1])
                kind == STORY_LIST && values.size in 2..4 -> storyList(values)
                kind == NAMES_BY_LETTER && values.size == 3 -> NamesKind.named(values[0])?.let { NamesByLetter(it, values[1], values[2]) }
                values.size == 2 -> writersPage(kind, values)
                else -> null
            }
        }

        /** The routes made of their kind and one part. */
        private fun routeWithOnePart(kind: String, value: String): AppRoute? = when (kind) {
            STORY -> Story(storySlug = value)
            STORY_CONTENTS -> StoryContents(storySlug = value)
            WRITER -> Writer(handle = value)
            AUTHOR -> Author(slug = value)
            WRITER_SHELVES -> WriterShelves(handle = value)
            SHELF -> Shelf(shelfId = value)
            EDIT_SHELF -> EditShelf(shelfId = value)
            LIBRARY_LIST -> LibraryList(listName = value)
            CHAT -> Chat(handle = value)
            FORUM_SEARCH -> ForumSearch(forumSlug = value)
            FORUM -> Forum(slug = value)
            THREAD -> thread(value)
            SPACE -> Space(slug = value)
            JOIN_CLASS -> JoinClass(code = value)
            CLASS_STORIES -> ClassStories(slug = value)
            CERTIFICATE -> Certificate(id = value)
            EARLIER_PROMPTS -> EarlierPrompts(promptId = value)
            LIBRARY_PROMPT -> value.toIntOrNull()?.let { LibraryPrompt(number = it) }
            PROMPT_LIST, CHARACTER_NAMES, NAME_SEARCH -> writersPage(kind, listOf(value))
            GUIDE -> Guide(guideKey = value)
            STORY_CHAPTERS -> StoryChapters(storySlug = value)
            STORY_SETTINGS -> StorySettings(storySlug = value)
            STORY_STATS -> StoryStats(storySlug = value)
            CHAPTER_EDITOR -> ChapterEditor(chapterCode = value)
            STORY_LANGUAGES -> StoryLanguages(storySlug = value)
            TRANSLATION_CHAPTERS -> TranslationChapters(editionSlug = value)
            TRANSLATE_CHAPTER -> TranslateChapter(chapterCode = value)
            CHAPTER_HISTORY -> ChapterHistory(chapterCode = value)
            STORY_WORLD -> StoryWorld(storySlug = value)
            STORY_SERIES -> StorySeries(storySlug = value)
            SERIES -> Series(seriesSlug = value)
            HELP_TOPIC -> HelpTopic(topic = unescaped(value))
            HELP_PAGE -> HelpPage(entryKey = unescaped(value))
            SUPPORT_REQUEST -> value.toIntOrNull()?.let { SupportRequest(number = it) }
            DECISION -> Decision(reference = value)
            SENT_REPORT -> SentReport(reference = value)
            TEAM_MESSAGE -> TeamMessage(noteId = value)
            LEGAL_DOCUMENT -> LegalDocument(slug = value)
            SETTINGS -> SettingsPage.named(value)?.let { SettingsPart(it) }
            else -> null
        }

        /** A list of prompts or names with its [values]: which kind and, for some, the topic or the language. */
        private fun writersPage(kind: String, values: List<String>): AppRoute? {
            val narrower = values.getOrNull(1)
            if (kind == PROMPT_LIST) return WritingKind.named(values[0])?.let { PromptList(it, narrower) }
            val names = NamesKind.named(values[0]) ?: return null
            return when (kind) {
                CHARACTER_NAMES -> CharacterNames(names, narrower)
                NAME_SEARCH -> NameSearch(names, narrower)
                else -> null
            }
        }

        /** A thread by its number, at one of its posts when [post] names one. */
        private fun thread(number: String, post: String? = null): AppRoute? =
            number.toLongOrNull()?.let { Thread(it, post?.toIntOrNull()) }

        /** The Atlas page with its [values]: the story, the page and, for some, an ID. */
        private fun atlasPage(values: List<String>): AppRoute? =
            AtlasPage.named(values[1])?.let { Atlas(values[0], it, values.getOrNull(2)) }

        /** The list with its [values]: kind, language and, for some, a key. */
        private fun storyList(values: List<String>): AppRoute? {
            val kind = StoryListKind.fromAddress(values[0]) ?: return null
            return StoryList(
                kind,
                values.getOrNull(2)?.let(::unescaped),
                values[1].takeUnless { it == NO_LANGUAGE },
                // A mood is only ever written after a key (S1-E16-107).
                values.getOrNull(3)?.let(::unescaped),
            )
        }
    }
}
