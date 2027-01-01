/*
 * Finds writers, threads, posts and spaces, and the words a misspelt search may have meant
 * (APPS-HUB-5; Together and Spaces since S1-E16-39).
 * Who calls it: SearchLoader. Stories come from StoryListRepository.
 * What it calls next: search_writers() and search_suggestion(), ForumRepository and SpaceRepository.
 * The database answers only with what this reader may see.
 */
package tech.ghemotoc.ui.search

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.nullable
import tech.ghemotoc.core.database.SearchSuggestionRpc
import tech.ghemotoc.core.database.SearchWritersRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.call
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.covers.coverWriterName
import tech.ghemotoc.ui.forums.ForumRepository
import tech.ghemotoc.ui.forums.FoundOrder
import tech.ghemotoc.ui.forums.FoundPostAnswer
import tech.ghemotoc.ui.spaces.SpaceAnswer
import tech.ghemotoc.ui.spaces.SpaceRepository
import tech.ghemotoc.ui.state.Listed

/** How many writers one page holds. */
private const val WRITERS_A_PAGE = 24

/** One writer a search found. @property storyCount the stories this reader may see. */
@Serializable
data class FoundWriter(
    val handle: String,
    @SerialName("display_name") val displayName: String,
    @SerialName("story_count") val storyCount: Int = 0,
) {
    /** The pen name, or "@username" for a writer without one. */
    val shownName: String get() = coverWriterName(handle, displayName)
}

/** One page of search_writers(). */
@Serializable
private data class FoundWritersAnswer(val total: Int = 0, val writers: List<FoundWriter> = emptyList())

/** Reads what a search finds besides stories. @param language the interface's, for the forums' names. */
class SearchRepository(private val calls: DatabaseCalls, language: String) {
    private val forums = ForumRepository(calls, language)
    private val spaces = SpaceRepository(calls)

    /** One page of the writers whose name answers [term]. */
    suspend fun writers(term: String, offset: Int): DataResult<Listed<FoundWriter>> {
        val args = SearchWritersRpc.Args(term = term, pageSize = WRITERS_A_PAGE.toDouble(), pageOffset = offset.toDouble())
        return calls
            .call(SearchWritersRpc.NAME, args, SearchWritersRpc.Args.serializer(), FoundWritersAnswer.serializer())
            .map { Listed(it.total, it.writers) }
    }

    /** One page of the threads and posts with [term] in them, best match first, in every forum. */
    suspend fun together(term: String, offset: Int): DataResult<Listed<FoundPostAnswer>> =
        forums.search(term, forumSlug = null, FoundOrder.Best, offset)

    /** One page of the spaces with [term] in their name or description. */
    suspend fun spaces(term: String, offset: Int): DataResult<Listed<SpaceAnswer>> = spaces.search(term, offset)

    /** "salt mine" for "slat mine", or null when nothing closer is known or the question failed. */
    suspend fun suggestion(term: String): String? {
        val args = SearchSuggestionRpc.Args(term)
        val answer =
            calls.call(SearchSuggestionRpc.NAME, args, SearchSuggestionRpc.Args.serializer(), SearchSuggestionRpc.result.nullable)
        // A missing hint isn't worth an error: the page still says that nothing was found.
        return (answer as? DataResult.Success)?.value
    }
}
