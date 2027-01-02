/*
 * Finds writers, threads, posts, spaces and tags, and the words a misspelt search may have meant
 * (APPS-HUB-5; Together and Spaces since S1-E16-39).
 * Who calls it: SearchLoader. Stories come from StoryListRepository.
 * What it calls next: search_writers(), search_suggestion(), search_tags() and trending_tags()
 * (S1-E16-112), ForumRepository and SpaceRepository.
 * The database answers only with what this reader may see.
 */
package tech.ghemotoc.ui.search

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.nullable
import kotlinx.serialization.builtins.serializer
import tech.ghemotoc.core.database.SearchSuggestionRpc
import tech.ghemotoc.core.database.SearchTagsRpc
import tech.ghemotoc.core.database.SearchWritersRpc
import tech.ghemotoc.core.database.TrendingTagsRpc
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

/** How many tags the first page and the typing hint show (board A07 of the website draws eight). */
private const val TAGS_SHOWN = 8

/** A tag that matches what is being typed. @property storyCount the stories this reader may see with it. */
@Serializable
data class FoundTag(val name: String, @SerialName("story_count") val storyCount: Int = 0)

/** One page of search_tags(). */
@Serializable
private data class FoundTagsAnswer(val total: Int = 0, val tags: List<FoundTag> = emptyList())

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

    /** The tags most read this week, most read first; empty when none, or when the question failed. */
    suspend fun trendingTags(): List<String> {
        val args = TrendingTagsRpc.Args(howMany = TAGS_SHOWN.toDouble())
        val answer = calls.call(TrendingTagsRpc.NAME, args, TrendingTagsRpc.Args.serializer(), ListSerializer(String.serializer()))
        // The page works without them, so a failure shows no error.
        return (answer as? DataResult.Success)?.value.orEmpty()
    }

    /** The approved tags whose name answers [term]; empty when none, or when the question failed. */
    suspend fun tagsLike(term: String): List<FoundTag> {
        val args = SearchTagsRpc.Args(term = term, pageSize = TAGS_SHOWN.toDouble(), pageOffset = 0.0)
        val answer = calls.call(SearchTagsRpc.NAME, args, SearchTagsRpc.Args.serializer(), FoundTagsAnswer.serializer())
        return (answer as? DataResult.Success)?.value?.tags.orEmpty()
    }

    /** "salt mine" for "slat mine", or null when nothing closer is known or the question failed. */
    suspend fun suggestion(term: String): String? {
        val args = SearchSuggestionRpc.Args(term)
        val answer =
            calls.call(SearchSuggestionRpc.NAME, args, SearchSuggestionRpc.Args.serializer(), SearchSuggestionRpc.result.nullable)
        // A missing hint isn't worth an error: the page still says that nothing was found.
        return (answer as? DataResult.Success)?.value
    }
}
