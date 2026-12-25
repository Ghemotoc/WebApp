/*
 * Gathers the lists of Browse and of Classics (APPS-HUB-5; S1-E16-18b).
 * Who calls it: BrowseViewModel and ClassicsViewModel.
 * What it calls next: StoryListRepository and featured_stories_now(), every question at the same time.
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
import tech.ghemotoc.data.call
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.stories.COOKBOOK_GENRES
import tech.ghemotoc.ui.stories.SHELF_SIZE
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.StoryListRepository
import tech.ghemotoc.ui.stories.StoryListRequest
import tech.ghemotoc.ui.stories.StoryShelfContent
import tech.ghemotoc.ui.stories.StorySort
import tech.ghemotoc.ui.stories.shelfOf

/** A shelf of fewer cookbooks would look forgotten, so Browse waits for five, as the website does. */
private const val FEWEST_COOKBOOKS = 5

/** The shelves of Browse, in order. */
private val BROWSE_SHELVES = listOf(
    StoryListKind.Picked,
    StoryListKind.Trending,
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
 * @property shelves the member's own picks, Trending, Completed, Classics and Cookbooks, without the empty ones.
 * @property genres the genres of cookbooks and guides, only under their shelf.
 */
data class BrowseContent(
    val featured: StoryCardAnswer?,
    val shelves: List<StoryShelfContent>,
    val genres: List<GenreCount> = emptyList(),
)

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
) {
    /** Browse for a member or a visitor. */
    suspend fun browse(isMember: Boolean): DataResult<BrowseContent> = coroutineScope {
        // Step 1: everything at once. Only a member has picks: they come from the genres chosen on joining.
        val featured = async { featured() }
        val kinds = BROWSE_SHELVES.filter { isMember || it != StoryListKind.Picked }
        // Step 2: a shelf that didn't come is a problem for the page, never a silent gap.
        val shelves = when (val answer = shelves(kinds.map { StoryListRequest(it) }, isMember)) {
            is DataResult.Failure -> return@coroutineScope answer
            is DataResult.Success -> answer.value.filterNot { it.request.kind == StoryListKind.Cookbooks && it.total < FEWEST_COOKBOOKS }
        }
        // Step 3: the genres belong to the cookbooks, so without that shelf nobody asks for them.
        val hasCookbooks = shelves.any { it.request.kind == StoryListKind.Cookbooks }
        DataResult.Success(BrowseContent(featured.await(), shelves, if (hasCookbooks) cookbookGenres(isMember) else emptyList()))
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
        val shelves = shelves(listOf("ro", "en", null).map { StoryListRequest(StoryListKind.Classics, language = it) }, isMember)
        val newestAnswer = newest.await()
        if (shelves is DataResult.Failure) return@coroutineScope shelves
        newestAnswer.map { ClassicsContent((shelves as DataResult.Success).value, it.stories) }
    }

    /** The starts of several lists, without the empty ones, or the first problem. */
    private suspend fun shelves(requests: List<StoryListRequest>, isMember: Boolean): DataResult<List<StoryShelfContent>> =
        coroutineScope {
            val answers = requests.map { async { shelf(it, isMember) } }.awaitAll()
            val problem = answers.firstOrNull { it is DataResult.Failure }
            if (problem is DataResult.Failure) return@coroutineScope problem
            val read = answers.filterIsInstance<DataResult.Success<StoryShelfContent>>().map { it.value }
            DataResult.Success(read.filter { it.stories.isNotEmpty() })
        }

    /** The start of one list. */
    private suspend fun shelf(request: StoryListRequest, isMember: Boolean): DataResult<StoryShelfContent> =
        lists.page(request, isMember, size = SHELF_SIZE).map { shelfOf(request, it) }
}
