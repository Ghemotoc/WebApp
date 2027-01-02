/*
 * Reads a story with the reader's shelf, place, follow and like, and saves what they change
 * (APPS-HUB-2; the website's src/features/library/api/library.ts and people/api/follows.ts).
 * Who calls it: StoryPageLoader.
 * What it calls next: get_story_page() through StoryRepository, and the library, follow and
 * confirm functions. They hold every rule about who may see or change what (CLAUDE.md, Apps).
 */
package tech.ghemotoc.ui.story

import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.nullable
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.buildJsonObject
import tech.ghemotoc.core.api.ClassicDownloadAnswer
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.core.database.ConfirmHistoricalDocumentRpc
import tech.ghemotoc.core.database.ConfirmMatureContentRpc
import tech.ghemotoc.core.database.FollowStoryRpc
import tech.ghemotoc.core.database.LibraryShelf
import tech.ghemotoc.core.database.LikeStoryRpc
import tech.ghemotoc.core.database.SetLibraryShelfRpc
import tech.ghemotoc.core.database.StoryFollowStateRpc
import tech.ghemotoc.core.database.StoryHasCopiedWorkNoteRpc
import tech.ghemotoc.core.database.StoryLibraryStateRpc
import tech.ghemotoc.core.database.StoryLikeStateRpc
import tech.ghemotoc.core.database.StoryMissingPartsRpc
import tech.ghemotoc.core.database.StorySeriesLineRpc
import tech.ghemotoc.core.rules.AppLanguages
import tech.ghemotoc.data.ClassicDownloadRepository
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.Genre
import tech.ghemotoc.data.Mood
import tech.ghemotoc.data.OpeningLanguageRepository
import tech.ghemotoc.data.StoryRepository
import tech.ghemotoc.data.call
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.bookfile.mayHaveDownload

/**
 * The historical-document words as the reader saw them. The record keeps them without the work's
 * name (GDPR art. 9: which works a person opens can reveal political opinions).
 */
data class HistoricalAcceptance(val textVersion: String, val locale: String, val shownText: String)

/** Reads and changes one story for one reader. */
class StoryPageRepository(
    private val calls: DatabaseCalls,
    private val visit: VisitAnswers,
    private val genres: suspend () -> List<Genre> = { emptyList() },
    private val moods: suspend () -> List<Mood> = { emptyList() },
    private val languages: OpeningLanguageRepository? = null,
    private val appLanguage: String = AppLanguages.DEFAULT,
) {
    private val stories = StoryRepository(calls)

    /** Reads what a downloaded classic is made of. */
    val downloads = ClassicDownloadRepository(calls)

    /**
     * The story, whether it can be downloaded, and for a member their shelf, place, follow and like.
     *
     * @return the content, or the first problem: a page that lost the reader's place without
     *   saying so would send them back to chapter one.
     */
    suspend fun page(storySlug: String, isMember: Boolean): DataResult<StoryPageContent> = coroutineScope {
        // Step 1: the story itself; a visitor has nothing more to read.
        val story = when (val answer = stories.storyPage(storySlug)) {
            is DataResult.Failure -> return@coroutineScope answer
            is DataResult.Success -> answer.value
        }
        // Step 2: whether a classic has a file. The page waits for it, so that no button turns up
        // under a finger; without an answer there is no button (board B29).
        val download = async { downloadFacts(story) }
        val series = async { series(story) }
        val missing = async { missingParts(story) }
        val hasCopiedNote = async { hasCopiedNote(story) }
        val opensInstead = async { opensInstead(story) }
        if (!isMember) {
            val visitors = contentFor(story, isMember, null, null)
                .copy(download = download.await(), series = series.await(), missing = missing.await())
            return@coroutineScope DataResult.Success(
                visitors.copy(hasCopiedNote = hasCopiedNote.await(), opensInstead = opensInstead.await()),
            )
        }

        // Step 3: the member's own part, side by side.
        val library = async { library(storySlug) }
        val follow = async { follow(storySlug) }
        val like = async { like(storySlug) }
        val libraryAnswer = library.await()
        val followAnswer = follow.await()
        val likeAnswer = like.await()
        val facts = download.await()
        val seriesLine = series.await()
        val missingParts = missing.await()
        val isNoted = hasCopiedNote.await()
        val otherEdition = opensInstead.await()
        if (libraryAnswer is DataResult.Failure) return@coroutineScope libraryAnswer
        followAnswer.map {
            contentFor(story, isMember, (libraryAnswer as DataResult.Success).value, it)
                .copy(download = facts, like = likeAnswer, series = seriesLine, missing = missingParts)
                .copy(hasCopiedNote = isNoted, opensInstead = otherEdition)
        }
    }

    /** What the file of a classic would say about it, or null: no download, or no answer. */
    private suspend fun downloadFacts(story: StoryPageAnswer): ClassicDownloadAnswer? {
        if (!story.mayHaveDownload) return null
        return when (val answer = downloads.facts(story.slug)) {
            is DataResult.Failure -> null
            is DataResult.Success -> answer.value
        }
    }

    /** The series the story is a book of, or null: none, or no answer. A classic is in no series. */
    private suspend fun series(story: StoryPageAnswer): StorySeriesLine? {
        if (story.isClassic) return null
        val answer = calls.call(
            StorySeriesLineRpc.NAME,
            StorySeriesLineRpc.Args(story.slug),
            StorySeriesLineRpc.Args.serializer(),
            StorySeriesLine.serializer().nullable,
        )
        return (answer as? DataResult.Success)?.value
    }

    /** The parts of a classic that aren't in the library; none when they can't be read (B21). */
    private suspend fun missingParts(story: StoryPageAnswer): List<MissingPart> {
        if (!story.isClassic || story.isOwner) return emptyList()
        val answer = calls.call(
            StoryMissingPartsRpc.NAME,
            StoryMissingPartsRpc.Args(story.slug),
            StoryMissingPartsRpc.Args.serializer(),
            ListSerializer(MissingPart.serializer()),
        )
        return (answer as? DataResult.Success)?.value.orEmpty()
    }

    /**
     * Whether moderators found parts copied from a published work (S1-E10-08). Without an answer there is
     * no note, the safe side for the writer. A classic is a published work itself.
     */
    private suspend fun hasCopiedNote(story: StoryPageAnswer): Boolean {
        if (story.isClassic) return false
        val args = StoryHasCopiedWorkNoteRpc.Args(story.id)
        val answer = calls.call(StoryHasCopiedWorkNoteRpc.NAME, args, StoryHasCopiedWorkNoteRpc.Args.serializer(), StoryHasCopiedWorkNoteRpc.result)
        return (answer as? DataResult.Success)?.value == true
    }

    /** The language this reader should see instead, or null to stay. A writer opens each of their own on purpose. */
    private suspend fun opensInstead(story: StoryPageAnswer): String? {
        if (languages == null || story.isOwner) return null
        return languages.editionFor(story.slug, story.editions, appLanguage)?.takeIf { it != story.slug }
    }

    /** Keeps the language the reader picked for [story]. */
    suspend fun chooseLanguage(story: StoryPageAnswer, editionSlug: String) {
        val language = story.editions.firstOrNull { it.slug == editionSlug }?.languageCode ?: return
        languages?.choose(story.editions, language)
    }

    /** Puts the parts together, with the question in front of the work when there is one. */
    private fun contentFor(story: StoryPageAnswer, isMember: Boolean, library: StoryLibrary?, follow: StoryFollow?) =
        StoryPageContent(story, isMember, library, follow, gateFor(story, isMember, visit))

    /** What stands around the story: ranks, lists and suggestions. */
    suspend fun around(storySlug: String): StoryAround = calls.storyAround(storySlug, genres, moods)

    /** Thanks the writer for a finished story. */
    suspend fun thank(storySlug: String): ThanksOutcome = calls.sendThanks(storySlug)

    /** The member's shelf and place. */
    suspend fun library(storySlug: String): DataResult<StoryLibrary?> = calls.call(
        StoryLibraryStateRpc.NAME,
        StoryLibraryStateRpc.Args(storySlug),
        StoryLibraryStateRpc.Args.serializer(),
        StoryLibrary.serializer().nullable,
    )

    /** Whether the member follows the story. */
    private suspend fun follow(storySlug: String): DataResult<StoryFollow?> = calls.call(
        StoryFollowStateRpc.NAME,
        StoryFollowStateRpc.Args(storySlug),
        StoryFollowStateRpc.Args.serializer(),
        StoryFollow.serializer().nullable,
    )

    /** Whether the member likes the story, or null without an answer: then the menu has no Like. */
    private suspend fun like(storySlug: String): StoryLike? {
        val answer = calls.call(
            StoryLikeStateRpc.NAME,
            StoryLikeStateRpc.Args(storySlug),
            StoryLikeStateRpc.Args.serializer(),
            StoryLike.serializer().nullable,
        )
        return (answer as? DataResult.Success)?.value
    }

    /** Puts the story on [shelf], or takes it off with null; answers the shelf it is on now. */
    suspend fun setShelf(storySlug: String, shelf: LibraryShelf?): DataResult<LibraryShelf?> {
        // The generated Args can't hold the null that takes a story off, so this one is built here.
        val args = buildJsonObject {
            put("story_slug", JsonPrimitive(storySlug))
            put(
                "wanted_shelf",
                if (shelf == null) JsonNull else DataJson.encodeToJsonElement(LibraryShelf.serializer(), shelf),
            )
        }
        return calls.call(SetLibraryShelfRpc.NAME, args, StoryLibrary.serializer()).map { it.shelf }
    }

    /** Follows or unfollows the story; a block leaves it "not following" without a word. */
    suspend fun setFollow(storySlug: String, shouldFollow: Boolean): DataResult<StoryFollow> = calls.call(
        FollowStoryRpc.NAME,
        FollowStoryRpc.Args(shouldFollow = shouldFollow, storySlug = storySlug),
        FollowStoryRpc.Args.serializer(),
        StoryFollow.serializer(),
    )

    /** Likes the story, or takes the like back. */
    suspend fun setLike(storySlug: String, shouldLike: Boolean): DataResult<StoryLike> = calls.call(
        LikeStoryRpc.NAME,
        LikeStoryRpc.Args(shouldLike = shouldLike, storySlug = storySlug),
        LikeStoryRpc.Args.serializer(),
        StoryLike.serializer(),
    )

    /**
     * Keeps the answer to the question in front of the work: a member's once for the account, a
     * visitor's until the app closes.
     *
     * @param acceptance the words accepted, for a historical document; null for the 18+ question.
     */
    suspend fun answerGate(isMember: Boolean, acceptance: HistoricalAcceptance?): DataResult<Unit> {
        if (!isMember) {
            visit.remember(isHistorical = acceptance != null)
            return DataResult.Success(Unit)
        }
        if (acceptance == null) return calls.call(ConfirmMatureContentRpc.NAME, null, ConfirmMatureContentRpc.result)
        return calls.call(
            ConfirmHistoricalDocumentRpc.NAME,
            ConfirmHistoricalDocumentRpc.Args(
                locale = acceptance.locale,
                shownText = acceptance.shownText,
                textVersion = acceptance.textVersion,
            ),
            ConfirmHistoricalDocumentRpc.Args.serializer(),
            ConfirmHistoricalDocumentRpc.result,
        )
    }
}
