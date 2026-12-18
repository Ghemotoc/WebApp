/*
 * Reads a story page and a chapter for the apps (APPS-3; milestone 1: the story page and reader).
 * Who calls it: the story page and reader view models in :shared:ui.
 * What it calls next: get_story_page() and get_chapter(), the same functions the website reads,
 * so ratings, blocks and the reader's age are checked once, in the database (CLAUDE.md rule 18).
 *
 * The functions return JSON; the screens that show them model the fields they use. Typed
 * classes come when the generator reads the functions' JSON shapes (a follow-up for APPS Core).
 */
package tech.ghemotoc.data

import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import tech.ghemotoc.core.database.GetChapterRpc
import tech.ghemotoc.core.database.GetStoryPageRpc

/** Reads stories and chapters. */
class StoryRepository(private val calls: DatabaseCalls) {
    /** The story page for [storySlug], or NotFound when it is missing or hidden from this reader. */
    suspend fun storyPage(storySlug: String): DataResult<JsonElement> =
        calls.call(
            GetStoryPageRpc.NAME,
            GetStoryPageRpc.Args(storySlug = storySlug),
            GetStoryPageRpc.Args.serializer(),
            GetStoryPageRpc.result,
        ).nullMeansNotFound()

    /** Chapter [chapterCode] of [storySlug], or NotFound when it is missing or hidden from this reader. */
    suspend fun chapter(storySlug: String, chapterCode: String): DataResult<JsonElement> =
        calls.call(
            GetChapterRpc.NAME,
            GetChapterRpc.Args(chapterCode = chapterCode, storySlug = storySlug),
            GetChapterRpc.Args.serializer(),
            GetChapterRpc.result,
        ).nullMeansNotFound()
}

/** A function that answers null found nothing this member may see: report it as NotFound. */
private fun DataResult<JsonElement>.nullMeansNotFound(): DataResult<JsonElement> =
    if (this is DataResult.Success && value is JsonNull) DataResult.Failure(DataProblem.NotFound) else this
