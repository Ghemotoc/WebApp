/*
 * Gathers the lists of Browse and of Classics (APPS-HUB-5).
 * Who calls it: BrowseViewModel and ClassicsViewModel.
 * What it calls next: StoryListRepository, one question a list, all at the same time.
 */
package tech.ghemotoc.ui.browse

import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.coroutineScope
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.stories.SHELF_SIZE
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.StoryListRepository
import tech.ghemotoc.ui.stories.StoryListRequest
import tech.ghemotoc.ui.stories.StoryShelfContent
import tech.ghemotoc.ui.stories.shelfOf

/** Browse shows the first few trending stories; the rest are one tap away. */
private const val TRENDING_ROWS = 5

/** Browse. @property picks the stories picked for a member, or new and rising ones. */
data class BrowseContent(val picks: StoryShelfContent, val trending: StoryShelfContent)

/** Classics. @property shelves one a language and one for the world, without the empty ones. */
data class ClassicsContent(val shelves: List<StoryShelfContent>, val total: Int)

/** Reads both pages. */
class BrowseRepository(private val lists: StoryListRepository) {
    /** Browse for a member or a visitor. */
    suspend fun browse(isMember: Boolean): DataResult<BrowseContent> = coroutineScope {
        val trending = async { shelf(StoryListRequest(StoryListKind.Trending), isMember, TRENDING_ROWS) }
        val picks = picks(isMember)
        val trendingAnswer = trending.await()
        if (picks is DataResult.Failure) return@coroutineScope picks
        trendingAnswer.map { BrowseContent((picks as DataResult.Success).value, it) }
    }

    /** What a member's own likes and genres pick; a visitor, or a member with none yet, gets rising stories. */
    private suspend fun picks(isMember: Boolean): DataResult<StoryShelfContent> {
        if (isMember) {
            val picked = shelf(StoryListRequest(StoryListKind.Picked), isMember = true)
            val hasPicks = picked is DataResult.Success && picked.value.stories.isNotEmpty()
            if (hasPicks) return picked
        }
        return shelf(StoryListRequest(StoryListKind.Rising), isMember)
    }

    /** Romanian, English and every language's classics, as on the website. */
    suspend fun classics(isMember: Boolean): DataResult<ClassicsContent> = coroutineScope {
        val answers = listOf("ro", "en", null)
            .map { language -> async { shelf(StoryListRequest(StoryListKind.Classics, language = language), isMember) } }
            .awaitAll()
        val problem = answers.firstOrNull { it is DataResult.Failure }
        if (problem is DataResult.Failure) return@coroutineScope problem
        val shelves = answers.filterIsInstance<DataResult.Success<StoryShelfContent>>().map { it.value }
        DataResult.Success(ClassicsContent(shelves.filter { it.stories.isNotEmpty() }, total = shelves.last().total))
    }

    /** The start of one list. */
    private suspend fun shelf(request: StoryListRequest, isMember: Boolean, size: Int = SHELF_SIZE): DataResult<StoryShelfContent> =
        lists.page(request, isMember, size = size).map { shelfOf(request, it) }
}
