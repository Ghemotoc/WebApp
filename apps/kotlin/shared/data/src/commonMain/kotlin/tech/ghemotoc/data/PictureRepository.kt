/*
 * Turns a picture the database described into one a screen can draw (APPS-PIC-1; the website's
 * src/features/pictures/api/pictures.ts).
 * Who calls it: the reader for the pictures in a chapter (ChapterAnswer.pictures), through
 * GhemotocBackend.pictures, and CoverRepository for uploaded covers.
 * What it calls next: FileAddresses. Storage signs a file only for a reader who may see it, so
 * the app adds no rule of its own.
 */
package tech.ghemotoc.data

import tech.ghemotoc.core.api.PictureStateAnswer
import kotlin.time.Clock
import kotlin.time.Duration
import kotlin.time.Duration.Companion.minutes

/** How long a signed address works. Short, because it works for anyone who has it. */
internal val SIGNED_ADDRESS_LIFE: Duration = 30.minutes

/** How long an address is handed out again; with [ASK_PICTURES_AGAIN] it stays under its life. */
internal val KEEP_ADDRESS_FOR: Duration = 15.minutes

/** A picture that stays on screen asks for its address again after this long. */
val ASK_PICTURES_AGAIN: Duration = 10.minutes

/** Makes an address for a private file that works for a while. */
interface FileAddresses {
    /** A signed address for the file at [path] in [bucket] that works for [life]. */
    suspend fun signed(bucket: String, path: String, life: Duration): DataResult<String>
}

/** What a screen draws for a picture. */
sealed interface PictureView {
    /**
     * The picture itself.
     *
     * @property address where the file is for now; it changes each time it is signed.
     * @property fileKey the same for as long as the file is, so a downloaded file is found again
     *   under a new address.
     */
    data class Shown(val address: String, val fileKey: String) : PictureView

    /** Still in its check: a box says so, never why. */
    data object BeingChecked : PictureView

    /** Taken down by a moderator. */
    data object Removed : PictureView
}

/** Finds the files behind pictures. */
class PictureRepository(private val files: FileAddresses, clock: Clock = Clock.System) {
    private val addresses = RecentAnswers<String>(KEEP_ADDRESS_FOR, clock)

    /**
     * What to draw for a picture.
     *
     * @param picture the picture as the database described it, or null when the answer left it
     *   out, which counts as still in its check, as on the website.
     * @return the view, or why the file has no address now.
     */
    suspend fun view(picture: PictureStateAnswer?): DataResult<PictureView> {
        // A removed picture is never drawn, even for the person who uploaded it.
        if (picture?.state == REMOVED) return DataResult.Success(PictureView.Removed)
        // No file means this reader may not see it yet.
        val bucket = picture?.bucket
        val path = picture?.path
        if (bucket == null || path == null) return DataResult.Success(PictureView.BeingChecked)
        val fileKey = "$bucket/$path"
        val address = addresses.of(fileKey) { files.signed(bucket, path, SIGNED_ADDRESS_LIFE) }
        return address.map { signed ->
            if (signed == null) PictureView.BeingChecked else PictureView.Shown(signed, fileKey)
        }
    }

    private companion object {
        /** The state of a picture a moderator took down (picture_state_json()). */
        const val REMOVED = "removed"
    }
}
