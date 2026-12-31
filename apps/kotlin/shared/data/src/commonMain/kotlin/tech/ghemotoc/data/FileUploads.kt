/*
 * Sending a member's own picture to the account (S1-E16-35, S1-E16-43; the website's
 * src/features/pictures/api/pictureUploads.ts).
 * Who calls it: OwnStoryRepository for a cover, ChapterPictureRepository for a picture in a
 * chapter and CharacterDetailsRepository for a character's. A profile picture goes the same way, with its own bucket and kind.
 * What it calls next: Supabase Storage under the bucket's own rules, register_picture(),
 * register_chapter_picture() or register_atlas_picture(), and the website's picture check, in that order.
 *
 * The picture is made ready on the phone first (ui/platform/PhotoPicker.kt): smaller, turned the
 * right way up, and without the place and the time the camera wrote in it.
 */
package tech.ghemotoc.data

import io.github.jan.supabase.SupabaseClient
import io.github.jan.supabase.storage.storage
import io.ktor.http.ContentType
import kotlin.uuid.ExperimentalUuidApi
import kotlin.uuid.Uuid
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.put
import tech.ghemotoc.core.database.PictureKind
import tech.ghemotoc.core.database.RegisterAtlasPictureRpc
import tech.ghemotoc.core.database.RegisterChapterPictureRpc
import tech.ghemotoc.core.database.RegisterPictureRpc

/** The longest file name the picture check takes. */
private const val LONGEST_NAME = 200

/** Where the website checks a new picture. */
private const val CHECK_PATH = "/api/picture-check"

/** Sends a file to the account's private storage. */
fun interface FileUploads {
    /** Saves the JPEG [bytes] as [path] in [bucket]. */
    suspend fun send(bucket: String, path: String, bytes: ByteArray): DataResult<Unit>
}

/** [FileUploads] through the Supabase client. */
internal class SupabaseFileUploads(private val client: SupabaseClient) : FileUploads {
    override suspend fun send(bucket: String, path: String, bytes: ByteArray): DataResult<Unit> = runCatchingData {
        client.storage.from(bucket).upload(path, bytes) { contentType = ContentType.Image.JPEG }
        Unit
    }
}

/** For previews and builds without a database: nothing can be sent. */
internal object UnavailableFileUploads : FileUploads {
    override suspend fun send(bucket: String, path: String, bytes: ByteArray): DataResult<Unit> =
        DataResult.Failure(DataProblem.ServerError)
}

/** A picture ready to send. @property name the file's name on the phone, which only the check reads. */
class ReadyPicture(val jpeg: ByteArray, val name: String)

/**
 * Where a kind of picture goes.
 *
 * @property bucket the private bucket.
 * @property kind what the account calls it.
 * @property mostBytes the largest file the bucket takes.
 */
enum class PicturePlace(internal val bucket: String, internal val kind: PictureKind, val mostBytes: Int) {
    Cover("covers", PictureKind.COVER, mostBytes = 5 * 1024 * 1024),
    Chapter("chapter-images", PictureKind.CHAPTER_PICTURE, mostBytes = 5 * 1024 * 1024),

    /** A character's picture in the Story Atlas. */
    Atlas("atlas-images", PictureKind.ATLAS_IMAGE, mostBytes = 5 * 1024 * 1024),
}

/** A picture the account has now. @property path its address in the bucket. */
class SentPicture(val id: String, val path: String)

/** Sends pictures. */
class PictureUploadRepository(
    private val files: FileUploads,
    private val calls: DatabaseCalls,
    private val website: WebsiteCalls,
) {
    /**
     * Sends [picture] and tells the account about it.
     *
     * @param folder the first part of its address: the row ID of the story or the chapter it is for.
     * @return where it is. TooMany when the member sent too many in a short time;
     *   NotAllowed when this account can't add pictures now.
     */
    @OptIn(ExperimentalUuidApi::class)
    suspend fun send(place: PicturePlace, folder: String, picture: ReadyPicture): DataResult<SentPicture> {
        val path = "$folder/${Uuid.random()}.jpg"
        return files.send(place.bucket, path, picture.jpeg)
            .then { register(place, path) }
            .map { pictureId ->
                askForCheck(pictureId, picture.name)
                SentPicture(pictureId, path)
            }
    }

    /** @return the picture's ID. */
    private suspend fun register(place: PicturePlace, path: String): DataResult<String> = when (place) {
        PicturePlace.Cover -> calls.call(
            RegisterPictureRpc.NAME,
            RegisterPictureRpc.Args(place.kind, place.bucket, path),
            RegisterPictureRpc.Args.serializer(),
            RegisterPictureRpc.result,
        )
        // This one checks that the folder is one of the member's own chapters.
        PicturePlace.Chapter -> calls.call(
            RegisterChapterPictureRpc.NAME,
            RegisterChapterPictureRpc.Args(path),
            RegisterChapterPictureRpc.Args.serializer(),
            RegisterChapterPictureRpc.result,
        )
        // This one checks that the folder is one of the member's own stories.
        PicturePlace.Atlas -> calls.call(
            RegisterAtlasPictureRpc.NAME,
            RegisterAtlasPictureRpc.Args(path),
            RegisterAtlasPictureRpc.Args.serializer(),
            RegisterAtlasPictureRpc.result,
        )
    }

    /** Without an answer the picture only waits longer for its check, so a failure stops nothing. */
    private suspend fun askForCheck(pictureId: String, name: String) {
        website.post(CHECK_PATH, buildJsonObject {
            put("pictureId", pictureId)
            put("originalName", name.take(LONGEST_NAME))
        })
    }
}
