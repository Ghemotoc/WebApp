/*
 * The cover a writer uploaded (APPS-3c, APPS-PIC-1).
 * Who calls it: UploadedCover in :shared:ui, for every story whose cover is an upload, through
 * GhemotocBackend.covers. Drawn covers need no call: the app draws them.
 * What it calls next: story_cover_picture(), which hides a cover the reader may not see (rating,
 * class, private or hidden by moderation), then PictureRepository for the file's address.
 */
package tech.ghemotoc.data

import kotlinx.serialization.builtins.nullable
import tech.ghemotoc.core.api.PictureStateAnswer
import tech.ghemotoc.core.database.StoryCoverPictureRpc
import kotlin.time.Clock

/** Finds uploaded covers. */
class CoverRepository(
    private val calls: DatabaseCalls,
    private val pictures: PictureRepository,
    clock: Clock = Clock.System,
) {
    private val recentCovers = RecentAnswers<PictureStateAnswer>(KEEP_ADDRESS_FOR, clock)

    /**
     * A story's uploaded cover, or null when there is none this reader may see: draw the automatic
     * cover then. A screen that stays open asks again after [ASK_PICTURES_AGAIN].
     */
    suspend fun uploadedCover(storySlug: String): DataResult<PictureView?> {
        val answer = recentCovers.of(storySlug) {
            calls.call(
                StoryCoverPictureRpc.NAME,
                StoryCoverPictureRpc.Args(storySlug),
                StoryCoverPictureRpc.Args.serializer(),
                PictureStateAnswer.serializer().nullable,
            )
        }
        return when (answer) {
            is DataResult.Failure -> answer
            is DataResult.Success -> answer.value?.let { pictures.view(it) } ?: DataResult.Success(null)
        }
    }

    /** The writer changed this story's picture, so the next question asks again. */
    suspend fun forget(storySlug: String) = recentCovers.forget(storySlug)
}
