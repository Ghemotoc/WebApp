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
import tech.ghemotoc.core.database.StoryNeedsCountryRpc
import tech.ghemotoc.core.database.StoryUnavailableHereRpc

/** What opening a chapter gives: its text, or word that this language doesn't have it yet. */
sealed interface ChapterReading {
    /**
     * The chapter. Its text may still be a teaser (`isTeaser`) or wait behind a gate
     * (`matureGate`, `needsAdultAnswer`), so the screen checks those before showing `body`.
     */
    data class Open(val chapter: ChapterAnswer) : ChapterReading

    /** This language edition has no such chapter yet; the answer says where the original is. */
    data class NotTranslatedYet(val answer: MissingTranslationAnswer) : ChapterReading

    /** The story isn't offered in the country the reader is in. */
    data object NotInThisCountry : ChapterReading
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

    /**
     * Chapter [chapterCode] of [storySlug], or NotFound when it is missing or hidden from this reader.
     *
     * A story that isn't offered in every country answers nothing until the country is known, so an empty
     * answer is asked for once more with a new country, as on the website (S1-E5-51, S1-E16-61).
     */
    suspend fun chapter(storySlug: String, chapterCode: String): DataResult<ChapterReading> {
        val first = chapterAnswer(storySlug, chapterCode)
        val answer = if (first.isEmpty() && calls.freshCountry()) chapterAnswer(storySlug, chapterCode) else first
        return when {
            answer.isEmpty() -> whyEmpty(storySlug)
            answer is DataResult.Success -> chapterReadingFrom(answer.value)
            else -> answer as DataResult.Failure
        }
    }

    private suspend fun chapterAnswer(storySlug: String, chapterCode: String): DataResult<JsonElement> = calls.call(
        GetChapterRpc.NAME,
        GetChapterRpc.Args(chapterCode = chapterCode, storySlug = storySlug),
        GetChapterRpc.Args.serializer(),
        GetChapterRpc.result,
    )

    /**
     * Why a chapter stayed empty. No country came: the usual problem with "Try again". The story is closed
     * in this country: the page says so. Anything else: NotFound, which doesn't say which.
     */
    private suspend fun whyEmpty(storySlug: String): DataResult<ChapterReading> {
        val needsCountry = calls.call(
            StoryNeedsCountryRpc.NAME,
            StoryNeedsCountryRpc.Args(storySlug = storySlug),
            StoryNeedsCountryRpc.Args.serializer(),
            StoryNeedsCountryRpc.result.nullable,
        )
        if (needsCountry.isYes()) return DataResult.Failure(DataProblem.ServerError)
        val isClosedHere = calls.call(
            StoryUnavailableHereRpc.NAME,
            StoryUnavailableHereRpc.Args(storySlug = storySlug),
            StoryUnavailableHereRpc.Args.serializer(),
            StoryUnavailableHereRpc.result.nullable,
        )
        return if (isClosedHere.isYes()) DataResult.Success(ChapterReading.NotInThisCountry) else DataResult.Failure(DataProblem.NotFound)
    }
}

/** True when get_chapter() answered null: this reader may not see the chapter. */
private fun DataResult<JsonElement>.isEmpty(): Boolean = this is DataResult.Success && value is JsonNull

/** True for a clear yes; a question that failed counts as no. */
private fun DataResult<Boolean?>.isYes(): Boolean = this is DataResult.Success && value == true

/** Sorts get_chapter()'s two answers apart: only the "not translated yet" one says so. */
private suspend fun chapterReadingFrom(answer: JsonElement): DataResult<ChapterReading> {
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
