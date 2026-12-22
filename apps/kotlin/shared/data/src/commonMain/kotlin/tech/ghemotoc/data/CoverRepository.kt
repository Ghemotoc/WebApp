/*
 * The address of a cover a writer uploaded (APPS-3c).
 * Who calls it: every screen that draws a story whose cover is an upload, through
 * GhemotocBackend.covers. Drawn covers need no call: the app draws them.
 * What it calls next: story_cover_picture(), which hides a cover the reader may not see (rating,
 * class, private or hidden by moderation), then FileAddresses for a signed address.
 */
package tech.ghemotoc.data

import kotlinx.serialization.builtins.nullable
import tech.ghemotoc.core.api.PictureStateAnswer
import tech.ghemotoc.core.database.StoryCoverPictureRpc
import kotlin.time.Duration
import kotlin.time.Duration.Companion.minutes

/** How long a signed address works. */
internal val SIGNED_ADDRESS_LIFE: Duration = 30.minutes

/** Makes an address for a private file that works for a while. */
interface FileAddresses {
    /** A signed address for the file at [path] in [bucket] that works for [life]. */
    suspend fun signed(bucket: String, path: String, life: Duration): DataResult<String>
}

/** Finds uploaded covers. */
class CoverRepository(private val calls: DatabaseCalls, private val files: FileAddresses) {
    /**
     * The address of a story's uploaded cover, or null when there is none this reader may see: draw
     * the automatic cover then. The address stops working after 30 minutes, so a screen that stays
     * open asks again after [FRESH_FOR].
     */
    suspend fun uploadedCover(storySlug: String): DataResult<String?> {
        // Step 1: the picture's state and, when this reader may see it, its file.
        val answer = calls.call(
            StoryCoverPictureRpc.NAME,
            StoryCoverPictureRpc.Args(storySlug),
            StoryCoverPictureRpc.Args.serializer(),
            PictureStateAnswer.serializer().nullable,
        )
        val picture = when (answer) {
            is DataResult.Failure -> return answer
            is DataResult.Success -> answer.value
        }
        // Step 2: a signed address; storage checks the same rules again.
        val bucket = picture?.bucket
        val path = picture?.path
        if (bucket == null || path == null) return DataResult.Success(null)
        return files.signed(bucket, path, SIGNED_ADDRESS_LIFE)
    }

    companion object {
        /** Ask for a new address after this long, before the old one stops working. */
        val FRESH_FOR: Duration = 20.minutes
    }
}
