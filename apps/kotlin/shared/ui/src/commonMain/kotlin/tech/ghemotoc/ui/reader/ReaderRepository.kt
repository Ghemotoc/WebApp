/*
 * Reads a chapter for one reader and saves their place, their read and their like (APPS-HUB-3;
 * the website's src/features/reading/api/chapter.ts and likes.ts, library/api/library.ts).
 * Who calls it: ReaderLoader.
 * What it calls next: get_chapter() through StoryRepository, my_place_in_chapter(),
 * save_reading_position(), record_chapter_read(), chapter_like_state() and like_chapter(), and
 * nextBook() at the end of a story.
 */
package tech.ghemotoc.ui.reader

import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.nullable
import tech.ghemotoc.ui.story.sendThanks
import tech.ghemotoc.ui.story.ThanksOutcome
import tech.ghemotoc.ui.story.StoryLibrary
import tech.ghemotoc.core.database.StoryLibraryStateRpc
import tech.ghemotoc.core.database.LibraryShelf
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.core.api.MissingTranslationAnswer
import tech.ghemotoc.core.database.ChapterLikeStateRpc
import tech.ghemotoc.core.database.LikeChapterRpc
import tech.ghemotoc.core.database.MyPlaceInChapterRpc
import tech.ghemotoc.core.database.RecordChapterReadRpc
import tech.ghemotoc.core.database.SaveReadingPositionRpc
import tech.ghemotoc.data.ChapterReading
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.StoryRepository
import tech.ghemotoc.data.call
import tech.ghemotoc.data.map

/** A chapter's likes, and whether this reader is one of them. */
@Serializable
data class ChapterLike(val liked: Boolean = false, @SerialName("like_count") val likeCount: Int = 0)

/** Where the reader stopped, 0 to 100. */
@Serializable
private data class SavedPlace(val percent: Double)

/** What opening a chapter shows. */
/** Whether the reader already thanked the writer of the story they finished. */
data class Thanks(val isSent: Boolean)

sealed interface ReaderContent {
    /**
     * The chapter.
     *
     * @property parts its text, ready to draw.
     * @property like null for a visitor, or when it couldn't be read.
     * @property savedPercent where a member stopped, when that is worth going back to.
     * @property nextBook the next book of the series, after the last chapter of a finished one.
     */
    data class Chapter(
        val answer: ChapterAnswer,
        val parts: List<ChapterPart>,
        val isMember: Boolean,
        val like: ChapterLike?,
        val savedPercent: Double?,
        val nextBook: NextBook? = null,
        /** "Thank the writer" after the last chapter, or null when the reader may not (S1-E16-107). */
        val thanks: Thanks? = null,
    ) : ReaderContent

    /** This language doesn't have the chapter yet. */
    data class NotTranslated(val answer: MissingTranslationAnswer) : ReaderContent

    /** The story isn't offered in the reader's country. */
    data object NotInThisCountry : ReaderContent
}

/** Reads and saves for one reader. */
class ReaderRepository(private val calls: DatabaseCalls) {
    private val stories = StoryRepository(calls)

    /**
     * The chapter with a member's like and place. Those two are extras: when they can't be read
     * the text still opens, without them.
     */
    suspend fun chapter(storySlug: String, chapterCode: String, isMember: Boolean): DataResult<ReaderContent> =
        when (val reading = stories.chapter(storySlug, chapterCode)) {
            is DataResult.Failure -> reading
            is DataResult.Success -> when (val answer = reading.value) {
                is ChapterReading.NotTranslatedYet -> DataResult.Success(ReaderContent.NotTranslated(answer.answer))
                ChapterReading.NotInThisCountry -> DataResult.Success(ReaderContent.NotInThisCountry)
                is ChapterReading.Open -> DataResult.Success(withExtras(storySlug, answer.chapter, isMember))
            }
        }

    /** Reads the extras side by side, once there is a text they belong to. */
    private suspend fun withExtras(storySlug: String, answer: ChapterAnswer, isMember: Boolean): ReaderContent.Chapter =
        coroutineScope {
            val parts = chapterParts(answer.body.orEmpty())
            if (doorOf(answer) != ReaderDoor.OPEN) {
                return@coroutineScope ReaderContent.Chapter(answer, parts, isMember, like = null, savedPercent = null)
            }
            val nextBook = async { if (answer.isStoryEnd && !answer.isFirstPartOnly) calls.nextBook(storySlug) else null }
            if (!isMember) {
                return@coroutineScope ReaderContent.Chapter(answer, parts, isMember, null, null, nextBook.await())
            }
            val like = async { like(storySlug, answer.code) }
            val place = async { place(storySlug, answer.code) }
            val thanks = async { if (mayThank(answer)) thanks(storySlug) else null }
            ReaderContent.Chapter(
                answer = answer,
                parts = parts,
                isMember = isMember,
                like = like.await(),
                savedPercent = place.await()?.takeIf { isWorthGoingBackTo(it) },
                nextBook = nextBook.await(),
                thanks = thanks.await(),
            )
        }

    /** The likes, or null when they can't be read. */
    /**
     * "Thank the writer" for a story the reader's shelf has under Finished, or null. The database
     * moves a story there when the place at the end of its last chapter is saved.
     */
    suspend fun thanks(storySlug: String): Thanks? {
        val library = calls.call(
            StoryLibraryStateRpc.NAME,
            StoryLibraryStateRpc.Args(storySlug),
            StoryLibraryStateRpc.Args.serializer(),
            StoryLibrary.serializer().nullable,
        ).orNull() ?: return null
        return Thanks(library.thanksSent).takeIf { library.shelf == LibraryShelf.FINISHED }
    }

    /** Thanks the writer of a finished story. */
    suspend fun thank(storySlug: String): ThanksOutcome = calls.sendThanks(storySlug)

    private suspend fun like(storySlug: String, chapterCode: String): ChapterLike? = calls.call(
        ChapterLikeStateRpc.NAME,
        ChapterLikeStateRpc.Args(chapterCode = chapterCode, storySlug = storySlug),
        ChapterLikeStateRpc.Args.serializer(),
        ChapterLike.serializer().nullable,
    ).orNull()

    /** The saved percent, or null when there is none. */
    private suspend fun place(storySlug: String, chapterCode: String): Double? = calls.call(
        MyPlaceInChapterRpc.NAME,
        MyPlaceInChapterRpc.Args(chapterCode = chapterCode, storySlug = storySlug),
        MyPlaceInChapterRpc.Args.serializer(),
        SavedPlace.serializer().nullable,
    ).orNull()?.percent

    /** Likes the chapter, or takes the like back. */
    suspend fun setLike(storySlug: String, chapterCode: String, shouldLike: Boolean): DataResult<ChapterLike> = calls.call(
        LikeChapterRpc.NAME,
        LikeChapterRpc.Args(chapterCode = chapterCode, shouldLike = shouldLike, storySlug = storySlug),
        LikeChapterRpc.Args.serializer(),
        ChapterLike.serializer(),
    )

    /** Saves how far the reader got, in whole percent; the website continues from the same place. */
    suspend fun savePlace(storySlug: String, chapterCode: String, percent: Int, deviceKind: String): DataResult<Unit> =
        calls.call(
            SaveReadingPositionRpc.NAME,
            SaveReadingPositionRpc.Args(
                chapterCode = chapterCode,
                deviceKind = deviceKind,
                readPercent = percent.toDouble(),
                storySlug = storySlug,
            ),
            SaveReadingPositionRpc.Args.serializer(),
            SaveReadingPositionRpc.result,
        ).map { }

    /** Adds one to the chapter's daily total; no record of who read it is kept. */
    suspend fun recordRead(storySlug: String, chapterCode: String): DataResult<Unit> = calls.call(
        RecordChapterReadRpc.NAME,
        RecordChapterReadRpc.Args(chapterCode = chapterCode, storySlug = storySlug),
        RecordChapterReadRpc.Args.serializer(),
        RecordChapterReadRpc.result,
    ).map { }
}

/** The value, or null for a problem that only costs an extra. */
/** Only at the story's end, and never to oneself. */
internal fun mayThank(chapter: ChapterAnswer): Boolean =
    chapter.isStoryEnd && !chapter.isFirstPartOnly && chapter.isOwner != true

private fun <T> DataResult<T>.orNull(): T? = (this as? DataResult.Success)?.value
