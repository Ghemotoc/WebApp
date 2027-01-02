/*
 * Reads a classic writer's page and their other works (S1-E16-111).
 * Who calls it: AuthorViewModel.
 * What it calls next: classic_author_page() and browse_stories('classic_author'), as the website
 * does. The database decides what this reader may open, by rating, block and country, and a writer
 * with fewer than three open works has no page. The app adds no rule of its own.
 */
package tech.ghemotoc.ui.authors

import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.core.database.BrowseStoriesRpc
import tech.ghemotoc.core.database.ClassicAuthorPageRpc
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.call
import tech.ghemotoc.ui.stories.StoryListAnswer

/** The kind of list, as browse_stories() knows it. */
private const val LIST_KIND = "classic_author"

/** How many works one page of the list holds, as on the website. */
const val WORKS_A_PAGE = 20

/** The writer's page and list. */
class AuthorRepository(private val calls: DatabaseCalls) {
    /**
     * The page at [slug]. An address that moved is followed once.
     *
     * @return NotFound when this reader finds no page there.
     */
    suspend fun page(slug: String, mayMove: Boolean = true): DataResult<AuthorPageAnswer> {
        val answer = calls.call(
            ClassicAuthorPageRpc.NAME,
            ClassicAuthorPageRpc.Args(slug),
            ClassicAuthorPageRpc.Args.serializer(),
            ClassicAuthorPageRpc.result,
        )
        if (answer !is DataResult.Success) return answer as DataResult.Failure
        val page: JsonElement = answer.value
        if (page is JsonNull) return DataResult.Failure(DataProblem.NotFound)
        val moved = ((page as? JsonObject)?.get("moved_to") as? JsonPrimitive)?.content
        if (moved != null) {
            return if (mayMove) page(moved, mayMove = false) else DataResult.Failure(DataProblem.NotFound)
        }
        // A shape this version can't read shows as "Could not load", never as a wrong page.
        val read = runCatching { DataJson.decodeFromJsonElement(AuthorPageAnswer.serializer(), page) }.getOrNull()
        return read?.let { DataResult.Success(it) } ?: DataResult.Failure(DataProblem.Unknown)
    }

    /**
     * The writer's works after [offset] of them, of one [kind] or of every kind. The list holds the
     * work under "Start here" too; the page leaves it out.
     */
    suspend fun works(authorId: String, kind: String?, offset: Int): DataResult<StoryListAnswer> = calls.call(
        BrowseStoriesRpc.NAME,
        BrowseStoriesRpc.Args(
            listKind = LIST_KIND,
            listKey = if (kind == null) authorId else "$authorId:$kind",
            pageSize = WORKS_A_PAGE.toDouble(),
            pageOffset = offset.toDouble(),
        ),
        BrowseStoriesRpc.Args.serializer(),
        StoryListAnswer.serializer(),
    )
}
