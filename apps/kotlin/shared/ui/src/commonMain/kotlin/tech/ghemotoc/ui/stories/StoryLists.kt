/*
 * Asks the database for one page of a list of stories (APPS-HUB-5; the website's storyLists.ts).
 * Who calls it: the view models of Search and of a full list, through PagedLoader; HomeRepository and
 * BrowseRepository, for their shelves.
 * What it calls next: browse_stories(), which applies every reader rule: ratings, blocks,
 * moderation and drafts (CLAUDE.md rule 18). The app only says which list, filters and order.
 */
package tech.ghemotoc.ui.stories

import tech.ghemotoc.core.database.BrowseStoriesRpc
import tech.ghemotoc.core.database.CompletionStatus
import tech.ghemotoc.core.database.StoryRating
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.ReadingLanguagesRepository
import tech.ghemotoc.data.call
import tech.ghemotoc.data.map

/** How many stories one page holds; the next page comes as the reader scrolls. */
const val STORIES_A_PAGE = 24

private const val ENGLISH = "en"

/** The language of a list that keeps to none, also in its address (the website's everyLanguage). */
const val EVERY_LANGUAGE = "any"

/**
 * The lists the app shows.
 *
 * @property key the database's name for it (browse_stories()'s list_kind).
 * @property address its name in the app's own addresses, which tells two lists with the same [key] apart.
 */
enum class StoryListKind(val key: String, val address: String = key) {
    Following("following"),
    Trending("trending"),

    /** The most read, in one country or everywhere; the request's key is the country (MARKETS-2d). */
    Popular("popular", address = "popular_in"),
    Picked("picked"),
    Rising("rising"),
    Completed("completed"),
    Newest("new"),
    Category("category"),
    Tag("tag"),
    Classics("classics"),
    Search("search"),
    Writer("writer"),

    /** Books with a recipe or a how-to guide in them. */
    Cookbooks("cookbooks"),

    /** The stories of one genre, the most read first. */
    Genre("popular"),
    ;

    /** True when the list keeps to the languages the reader reads (MARKETS-2c). */
    val followsReadingLanguages: Boolean
        get() = this != Classics && this != Search && this != Following && this != Writer

    /** The order the database gives the list when nobody picks one (its list_default_sort()). */
    val ownSort: StorySort
        get() = when (this) {
            Newest -> StorySort.NewestStory
            Following, Writer -> StorySort.NewestChapter
            Search -> StorySort.BestMatch
            else -> StorySort.MostRead
        }

    companion object {
        /** The list with this [address], or null for a name this version doesn't know. */
        fun fromAddress(address: String): StoryListKind? = entries.firstOrNull { it.address == address }
    }
}

/** The orders the app offers. @property key the database's name for it. */
enum class StorySort(val key: String) {
    BestMatch("relevance"),
    MostRead("popular"),
    NewestChapter("updated"),
    NewestStory("newest"),
    TitleAZ("title_az"),
}

/** How long a story is. @property key the database's name for it: under 10 chapters, or 10 and more. */
enum class StoryLength(val key: String) {
    Short("short"),
    Long("long"),
}

/**
 * Which list, with its filters.
 *
 * @property key the category, the genre, the tag, the writer or the search words, for those lists; for
 *   Popular the country, or null for everywhere.
 * @property rating only stories with this rating's name; ALL_AGES stands for Everyone, which is stored
 *   as ALL_AGES or V13_PLUS (S1-E3-15).
 * @property language only this language, EVERY_LANGUAGE for no filter, or null for the list's own rule.
 * @property mood the slug of a mood.
 * @property cookbookChips what a book must hold; only the pages of COOKBOOK_GENRES offer it.
 */
data class StoryListRequest(
    val kind: StoryListKind,
    val key: String? = null,
    val completion: CompletionStatus? = null,
    val rating: StoryRating? = null,
    val sort: StorySort = kind.ownSort,
    val language: String? = null,
    val mood: String? = null,
    val length: StoryLength? = null,
    val cookbookChips: Set<CookbookChip> = emptySet(),
) {
    /**
     * True when the reader may pick one language. The other lists follow the reading languages of
     * Settings, or are one language's list to begin with.
     */
    val canPickLanguage: Boolean get() = kind == StoryListKind.Search

    /** The language as a filter, and not as the list's own. */
    private val pickedLanguage: String? get() = language.takeIf { canPickLanguage }

    /** True when a filter narrows the list, so an empty one can offer to take it off. */
    val isFiltered: Boolean
        get() = cookbookChips.isNotEmpty() || listOf(completion, rating, mood, length, pickedLanguage).any { it != null }

    /** The database's list: with a chip on, a genre lists only its books of recipes and guides. */
    internal val askedKind: StoryListKind get() = if (cookbookChips.isEmpty()) kind else StoryListKind.Cookbooks

    /** What the database takes as the list's key: a genre and a country go in places of their own, and the chips here. */
    internal val askedKey: String?
        get() = when {
            // In one order, so that the same chips always ask the same question.
            cookbookChips.isNotEmpty() -> CookbookChip.entries.filter { it in cookbookChips }.joinToString(",") { it.key }
            kind == StoryListKind.Genre || kind == StoryListKind.Popular -> null
            else -> key
        }

    /** The same list without its filters. */
    fun withoutFilters(): StoryListRequest = copy(
        completion = null,
        rating = null,
        mood = null,
        length = null,
        language = if (canPickLanguage) null else language,
        cookbookChips = emptySet(),
    )
}

/** Whether this rating is shown as Everyone (S1-E3-15; isForEveryone() on the website). */
private val StoryRating?.isForEveryone: Boolean get() = this == StoryRating.ALL_AGES || this == StoryRating.V13_PLUS

/** Reads the lists. @param interfaceLanguage the app's language, for a reader who picked no languages. */
class StoryListRepository(private val calls: DatabaseCalls, private val interfaceLanguage: String) {
    private val readingLanguages = ReadingLanguagesRepository(calls)

    /**
     * One page of a list.
     *
     * @param isMember only a member can have picked reading languages.
     * @param offset how many stories are on screen already.
     * @param size how many to read, 60 at most.
     * @param languagesFirst the languages whose stories come first, or null for the list's own order.
     */
    suspend fun page(
        request: StoryListRequest,
        isMember: Boolean,
        offset: Int = 0,
        size: Int = STORIES_A_PAGE,
        languagesFirst: String? = null,
    ): DataResult<StoryListAnswer> {
        // Step 1: the languages the list is in.
        val languages = languagesOf(request, isMember)
        // Step 2: the page itself.
        val args = BrowseStoriesRpc.Args(
            listKind = request.askedKind.key,
            listKey = request.askedKey,
            popularIn = request.key.takeIf { request.kind == StoryListKind.Popular },
            genreSlug = request.key.takeIf { request.kind == StoryListKind.Genre },
            completion = request.completion,
            storyRating = request.rating.takeUnless { it.isForEveryone },
            // Everyone is two stored ratings, and "up to 13_plus" finds both, as on the website.
            highestRating = StoryRating.V13_PLUS.takeIf { request.rating.isForEveryone },
            storyLength = request.length?.key,
            moodSlug = request.mood,
            sortOrder = request.sort.key,
            language = languages,
            languagesFirst = languagesFirst,
            pageSize = size.toDouble(),
            pageOffset = offset.toDouble(),
        )
        return calls.call(BrowseStoriesRpc.NAME, args, BrowseStoriesRpc.Args.serializer(), StoryListAnswer.serializer())
    }

    /**
     * The start of a list, for one shelf. A public shelf with too few stories in the reader's
     * languages is read once more in every language, theirs first (S1-E16-29; the website's
     * useStoryShelf.ts). The list keeps its own order, so Trending fills up with trending stories.
     *
     * @return the shelf; its request names every language when it was filled up, so that the whole
     *   list opens on what the shelf counts.
     */
    suspend fun shelf(request: StoryListRequest, isMember: Boolean): DataResult<StoryShelfContent> {
        // Step 1: the list in the reader's languages.
        val own = page(request, isMember, size = SHELF_SIZE).map { shelfOf(request, it) }
        if (own !is DataResult.Success || !own.value.isTooSmall) return own
        // Step 2: too few for a shelf, so the same list in every language.
        val filled = request.copy(language = EVERY_LANGUAGE)
        val ownLanguages = languagesOf(request, isMember)
        return page(filled, isMember, size = SHELF_SIZE, languagesFirst = ownLanguages).map { shelfOf(filled, it) }
    }

    /** The reader's own languages, unless the page asks for one language or the list has its own rule. */
    suspend fun languagesOf(request: StoryListRequest, isMember: Boolean): String? {
        val isOwnLanguages = request.language == null && request.kind.followsReadingLanguages
        return if (isOwnLanguages) languagesToRead(isMember) else request.language.takeUnless { it == EVERY_LANGUAGE }
    }

    /** The languages the member picked in Settings; a visitor reads in the app's language. */
    private suspend fun languagesToRead(isMember: Boolean): String {
        if (!isMember) return interfaceLanguage
        // A pick that can't be read gives the default: stories are better than none.
        val answer = readingLanguages.mine()
        val picked = if (answer is DataResult.Success) answer.value else emptyList()
        return picked.joinToString(",").ifEmpty { defaultLanguages(interfaceLanguage) }
    }
}

/**
 * The languages for a member who picked none: every other language adds English, as on the
 * website (src/features/language/api/readingLanguages.ts).
 */
fun defaultLanguages(interfaceLanguage: String): String =
    if (interfaceLanguage == ENGLISH) ENGLISH else "$interfaceLanguage,$ENGLISH"

/** A shelf holds at most 20 stories (DoD). */
const val SHELF_SIZE = 20

/** The fewest stories a public shelf shows (S1-E5-24; the website's shelfMinimum.ts). */
const val SHELF_MINIMUM = 5

/**
 * One shelf and the list it is the start of.
 *
 * @property total how many the whole list holds.
 * @property rankedIn the country whose readers gave Popular its order, or null for everyone's: a country
 *   with too few read stories gets everyone's order.
 */
data class StoryShelfContent(
    val request: StoryListRequest,
    val stories: List<StoryCardAnswer>,
    val total: Int,
    val rankedIn: String? = null,
) {
    /** True when the list goes on past the shelf. */
    val hasMore: Boolean get() = total > stories.size

    /**
     * True for a public shelf with fewer than five stories, which doesn't show: one or two covers
     * look forgotten. Several Bibles or anthems count as one. A member's own rows always show, because one story there is true and useful.
     */
    val isTooSmall: Boolean
        get() = isPublic && oneOfAKind(stories).size < SHELF_MINIMUM

    /** A list for everyone in the reader's languages; a genre's or a tag's page has a row of its own. */
    private val isPublic: Boolean
        get() = request.kind.followsReadingLanguages && request.kind != StoryListKind.Picked &&
            (request.key == null || request.kind == StoryListKind.Popular)
}

/** The shelf at the start of [list]; Completed shows at most one Bible and one anthem (S1-E11-85). */
fun shelfOf(request: StoryListRequest, list: StoryListAnswer): StoryShelfContent {
    val stories = list.stories.take(SHELF_SIZE)
    val shown = if (request.kind == StoryListKind.Completed) oneOfAKind(stories) else stories
    return StoryShelfContent(request, shown, list.total, list.popularIn)
}
