/*
 * The pictures of the member's own chapters (S1-E16-43; S1-E3-09 on the website).
 * Who calls it: the editor, through GhemotocBackend.chapterPictures.
 * What it calls next: PictureUploadRepository to send one, and my_picture_states() to see them.
 */
package tech.ghemotoc.data

import kotlinx.serialization.builtins.MapSerializer
import kotlinx.serialization.builtins.serializer
import tech.ghemotoc.core.api.PictureStateAnswer
import tech.ghemotoc.core.database.MyPictureStatesRpc

/** Sends and finds the pictures of a chapter. */
class ChapterPictureRepository(private val calls: DatabaseCalls, private val uploads: PictureUploadRepository) {
    /**
     * Sends [picture] to the chapter with row [chapterId].
     * @return the ID that the chapter's text names it by; the same problems as PictureUploadRepository.send().
     */
    suspend fun send(chapterId: String, picture: ReadyPicture): DataResult<String> =
        uploads.send(PicturePlace.Chapter, chapterId, picture).map { it.id }

    /** How the member's own pictures stand, by ID; one that is gone is left out. */
    suspend fun states(pictureIds: List<String>): DataResult<Map<String, PictureStateAnswer>> = calls.call(
        MyPictureStatesRpc.NAME,
        MyPictureStatesRpc.Args(pictureIds),
        MyPictureStatesRpc.Args.serializer(),
        MapSerializer(String.serializer(), PictureStateAnswer.serializer()),
    )
}
