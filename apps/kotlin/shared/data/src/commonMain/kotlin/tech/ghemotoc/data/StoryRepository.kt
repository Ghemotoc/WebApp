/*
 * Reads a story page and a chapter for the apps (APPS-3; typed answers APPS-3b).
 * Who calls it: the story page and reader view models in :shared:ui.
 * What it calls next: get_story_page() and get_chapter(), the same functions the website reads,
 * so ratings, blocks and the reader's age are checked once, in the database (CLAUDE.md rule 18).
 *
 * The answers' classes (tech.ghemotoc.core.api) are generated from src/schemas/readingAnswers.ts,
 * the same shapes the website's row types come from.
 */
package tech.ghemotoc.data

import kotlinx.serialization.builtins.nullable
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.core.api.MissingTranslationAnswer
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.core.database.GetChapterRpc
import tech.ghemotoc.core.database.GetStoryPageRpc

/** What opening a chapter gives: its text, or word that this language doesn't have it yet. */
sealed interface ChapterReading {
    /**
     * The chapter. Its text may still be a teaser (`isTeaser`) or wait behind a gate
     * (`matureGate`, `needsAdultAnswer`), so the screen checks those before showing `body`.
     */
    data class Open(val chapter: ChapterAnswer) : ChapterReading

    /** This language edition has no such chapter yet; the answer says where the original is. */
    data class NotTranslatedYet(val answer: MissingTranslationAnswer) : ChapterReading
}

/** Reads stories and chapters. */
class StoryRepository(private val calls: DatabaseCalls) {
    /** The story page for [storySlug], or NotFound when it is missing or hidden from this reader. */
    suspend fun storyPage(storySlug: String): DataResult<StoryPageAnswer> =
        calls.call(
            GetStoryPageRpc.NAME,
            GetStoryPageRpc.Args(storySlug = storySlug),
            GetStoryPageRpc.Args.serializer(),
            StoryPageAnswer.serializer().nullable,
        ).nullMeansNotFound()

    /** Chapter [chapterCode] of [storySlug], or NotFound when it is missing or hidden from this reader. */
    suspend fun chapter(storySlug: String, chapterCode: String): DataResult<ChapterReading> {
        val answer = calls.call(
            GetChapterRpc.NAME,
            GetChapterRpc.Args(chapterCode = chapterCode, storySlug = storySlug),
            GetChapterRpc.Args.serializer(),
            GetChapterRpc.result,
        )
        return when (answer) {
            is DataResult.Failure -> answer
            is DataResult.Success -> chapterReadingFrom(answer.value)
        }
    }
}

/** Sorts get_chapter()'s two answers apart: only the "not translated yet" one says so. */
private suspend fun chapterReadingFrom(answer: JsonElement): DataResult<ChapterReading> {
    // The function answers null when this reader may not see the chapter.
    if (answer is JsonNull) return DataResult.Failure(DataProblem.NotFound)
    // An answer this version can't read becomes a problem on screen, never a crash.
    return runCatchingData {
        if (answer is JsonObject && "missing_translation" in answer) {
            ChapterReading.NotTranslatedYet(
                DataJson.decodeFromJsonElement(MissingTranslationAnswer.serializer(), answer),
            )
        } else {
            ChapterReading.Open(DataJson.decodeFromJsonElement(ChapterAnswer.serializer(), answer))
        }
    }
}

/** A function that answers null found nothing this member may see: report it as NotFound. */
private fun <T : Any> DataResult<T?>.nullMeansNotFound(): DataResult<T> =
    when (this) {
        is DataResult.Failure -> this
        is DataResult.Success -> value?.let { DataResult.Success(it) } ?: DataResult.Failure(DataProblem.NotFound)
    }
