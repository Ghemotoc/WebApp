/*
 * Gathers the lists of Browse and of Classics (APPS-HUB-5; S1-E16-18b).
 * Who calls it: BrowseViewModel and ClassicsViewModel.
 * What it calls next: StoryListRepository, SuggestedWritersRepository, PopularPlacesRepository and
 * featured_stories_now(), every question at the same time.
 */
package tech.ghemotoc.ui.browse

import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.coroutineScope
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.MapSerializer
import kotlinx.serialization.builtins.serializer
import tech.ghemotoc.core.database.CookbookGenreCountsRpc
import tech.ghemotoc.core.database.FeaturedStoriesNowRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.Genre
import tech.ghemotoc.data.GenresRepository
import tech.ghemotoc.data.PopularPlaces
import tech.ghemotoc.data.PopularPlacesRepository
import tech.ghemotoc.data.call
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.stories.COOKBOOK_GENRES
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.StoryListRepository
import tech.ghemotoc.ui.stories.StoryListRequest
import tech.ghemotoc.ui.stories.StoryShelfContent
import tech.ghemotoc.ui.stories.StorySort

/** The shelves of Browse, in the website's order. Popular starts on the reader's country, so it is read on its own. */
private val BROWSE_SHELVES = listOf(
    StoryListKind.Picked,
    StoryListKind.Popular,
    StoryListKind.Completed,
    StoryListKind.Classics,
    StoryListKind.Cookbooks,
)

/** cookbook_genre_counts() answers {"cookery": 264, …}. */
private val GenreCounts = MapSerializer(String.serializer(), Int.serializer())

/** Classics shows the last few that were added. */
private const val NEWEST_CLASSICS = 3

/**
 * Browse.
 *
 * @property featured the story the team put first this week, or null.
 * @property shelves the member's own picks, Popular, Completed, Classics and Cookbooks, without the empty
 *   ones and without a public one of fewer than five.
 * @property genres the genres of cookbooks and guides, only under their shelf.
 * @property writers new and rising writers, and the ones to follow this week.
 * @property popularCountries what Popular can be ranked by; empty when there is no choice to show.
 */
data class BrowseContent(
    val featured: StoryCardAnswer?,
    val shelves: List<StoryShelfContent>,
    val genres: List<GenreCount> = emptyList(),
    val writers: SuggestedWriters = SuggestedWriters(),
    val popularCountries: List<String> = emptyList(),
) {
    /** The same page with Popular as [shelf]; the reader chose its country. */
    fun withPopular(shelf: StoryShelfContent): BrowseContent =
        copy(shelves = shelves.map { if (it.request.kind == StoryListKind.Popular) shelf else it })
}

/** A genre and how many books this reader may see in it. */
data class GenreCount(val genre: Genre, val books: Int)

/**
 * Classics.
 *
 * @property shelves one a language and one for the world, without the empty ones.
 * @property newest the last ones added, newest first.
 */
data class ClassicsContent(val shelves: List<StoryShelfContent>, val newest: List<StoryCardAnswer>)

/** Reads both pages. */
class BrowseRepository(
    private val calls: DatabaseCalls,
    private val lists: StoryListRepository,
    private val genres: GenresRepository,
    private val places: PopularPlacesRepository,
) {
    private val suggested = SuggestedWritersRepository(calls)

    /** Browse for a member or a visitor. */
    suspend fun browse(isMember: Boolean): DataResult<BrowseContent> = coroutineScope {
        // Step 1: everything at once. Only a member has picks: they come from the genres chosen on joining.
        val featured = async { featured() }
        val writers = async { suggested.read(isMember) }
        val popularPlaces = async { places.forReader(isMember) }
        val kinds = BROWSE_SHELVES.filter { isMember || it != StoryListKind.Picked }
        // Step 2: a shelf that didn't come is a problem for the page, never a silent gap.
        val requestOf: suspend (StoryListKind) -> StoryListRequest = { kind ->
            StoryListRequest(kind, key = if (kind == StoryListKind.Popular) popularPlaces.await().start else null)
        }
        val shelves = when (val answer = shelves(kinds, requestOf, isMember)) {
            is DataResult.Failure -> return@coroutineScope answer
            is DataResult.Success -> answer.value
        }
        // Step 3: the genres belong to the cookbooks, so without that shelf nobody asks for them.
        val hasCookbooks = shelves.any { it.request.kind == StoryListKind.Cookbooks }
        val genres = if (hasCookbooks) cookbookGenres(isMember) else emptyList()
        DataResult.Success(
            BrowseContent(featured.await(), shelves, genres, writers.await(), countriesToOffer(popularPlaces.await(), shelves)),
        )
    }

    /** Popular by another country, or null for everywhere. */
    suspend fun popularIn(country: String?, isMember: Boolean): DataResult<StoryShelfContent> =
        lists.shelf(StoryListRequest(StoryListKind.Popular, country), isMember)

    /**
     * The countries under Popular. When the reader's own country has too few read stories, the shelf
     * shows everyone's order and says nothing about countries (S1-E20-02; Robert, 31 Dec 2026).
     */
    private fun countriesToOffer(places: PopularPlaces, shelves: List<StoryShelfContent>): List<String> {
        val popular = shelves.firstOrNull { it.request.kind == StoryListKind.Popular }
        val fellBack = places.start != null && popular?.rankedIn == null
        return if (fellBack) emptyList() else places.countries
    }

    /** The genres with at least one book; the page is whole without them, so a problem means none. */
    private suspend fun cookbookGenres(isMember: Boolean): List<GenreCount> = coroutineScope {
        // The same languages as the shelf, so that a row never promises books its page doesn't list.
        val args = CookbookGenreCountsRpc.Args(lists.languagesOf(StoryListRequest(StoryListKind.Cookbooks), isMember))
        val names = async { genres.all() }
        val counts = calls.call(CookbookGenreCountsRpc.NAME, args, CookbookGenreCountsRpc.Args.serializer(), GenreCounts)
        val named = names.await()
        if (counts !is DataResult.Success || named !is DataResult.Success) return@coroutineScope emptyList()
        COOKBOOK_GENRES.mapNotNull { slug ->
            val genre = named.value.firstOrNull { it.slug == slug } ?: return@mapNotNull null
            GenreCount(genre, counts.value[slug] ?: 0).takeIf { it.books > 0 }
        }
    }

    /** The first featured story; a page is whole without it, so a problem means none. */
    private suspend fun featured(): StoryCardAnswer? {
        val answer = calls.call(FeaturedStoriesNowRpc.NAME, null, ListSerializer(StoryCardAnswer.serializer()))
        return if (answer is DataResult.Success) answer.value.firstOrNull() else null
    }

    /** Romanian, English and every language's classics, as on the website, and the newest ones. */
    suspend fun classics(isMember: Boolean): DataResult<ClassicsContent> = coroutineScope {
        val newestFirst = StoryListRequest(StoryListKind.Classics, sort = StorySort.NewestStory)
        val newest = async { lists.page(newestFirst, isMember, size = NEWEST_CLASSICS) }
        val shelves = shelves(listOf("ro", "en", null), { StoryListRequest(StoryListKind.Classics, language = it) }, isMember)
        val newestAnswer = newest.await()
        if (shelves is DataResult.Failure) return@coroutineScope shelves
        newestAnswer.map { ClassicsContent((shelves as DataResult.Success).value, it.stories) }
    }

    /** The starts of several lists, without the empty and the too small ones, or the first problem. */
    private suspend fun <Name> shelves(
        names: List<Name>,
        requestOf: suspend (Name) -> StoryListRequest,
        isMember: Boolean,
    ): DataResult<List<StoryShelfContent>> =
        coroutineScope {
            // Each on its own: only Popular waits for the reader's country.
            val answers = names.map { async { lists.shelf(requestOf(it), isMember) } }.awaitAll()
            val problem = answers.firstOrNull { it is DataResult.Failure }
            if (problem is DataResult.Failure) return@coroutineScope problem
            val read = answers.filterIsInstance<DataResult.Success<StoryShelfContent>>().map { it.value }
            DataResult.Success(read.filter { it.stories.isNotEmpty() && !it.isTooSmall })
        }
}
