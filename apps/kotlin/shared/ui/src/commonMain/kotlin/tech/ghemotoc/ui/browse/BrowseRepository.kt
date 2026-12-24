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
import tech.ghemotoc.core.database.FeaturedStoriesNowRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.stories.SHELF_SIZE
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.StoryListRepository
import tech.ghemotoc.ui.stories.StoryListRequest
import tech.ghemotoc.ui.stories.StoryShelfContent
import tech.ghemotoc.ui.stories.StorySort
import tech.ghemotoc.ui.stories.shelfOf

/** Classics shows the last few that were added. */
private const val NEWEST_CLASSICS = 3

/**
 * Browse.
 *
 * @property featured the story the team put first this week, or null.
 * @property shelves the member's own picks, Trending, Completed and Classics, without the empty ones.
 */
data class BrowseContent(val featured: StoryCardAnswer?, val shelves: List<StoryShelfContent>)

/**
 * Classics.
 *
 * @property shelves one a language and one for the world, without the empty ones.
 * @property newest the last ones added, newest first.
 */
data class ClassicsContent(val shelves: List<StoryShelfContent>, val newest: List<StoryCardAnswer>)

/** Reads both pages. */
class BrowseRepository(private val calls: DatabaseCalls, private val lists: StoryListRepository) {
    /** Browse for a member or a visitor. */
    suspend fun browse(isMember: Boolean): DataResult<BrowseContent> = coroutineScope {
        // Step 1: everything at once. Only a member has picks: they come from the genres chosen on joining.
        val featured = async { featured() }
        val kinds = listOf(StoryListKind.Picked, StoryListKind.Trending, StoryListKind.Completed, StoryListKind.Classics)
        val shelves = shelves(kinds.filter { isMember || it != StoryListKind.Picked }.map { StoryListRequest(it) }, isMember)
        // Step 2: a shelf that didn't come is a problem for the page, never a silent gap.
        shelves.map { BrowseContent(featured.await(), it) }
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
