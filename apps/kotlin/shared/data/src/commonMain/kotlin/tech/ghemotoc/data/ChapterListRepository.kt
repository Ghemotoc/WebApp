/*
 * Changes a chapter from the list of chapters: its place, whether readers can open it, and deleting
 * it (S1-E16-14; S1-E3-04 on the website, src/features/writing/api/manageChapters.ts).
 * Who calls it: WriteViewModel, through GhemotocBackend.chapterList.
 * What it calls next: move_chapter(), unpublish_chapter() and delete_chapter(). The database checks
 * that the chapter is the member's own and keeps the numbers without gaps.
 */
package tech.ghemotoc.data

import kotlinx.serialization.KSerializer
import kotlinx.serialization.Serializable
import tech.ghemotoc.core.database.DeleteChapterRpc
import tech.ghemotoc.core.database.MoveChapterRpc
import tech.ghemotoc.core.database.UnpublishChapterRpc

/** One place earlier or later, as move_chapter() counts it. */
private const val EARLIER = -1.0
private const val LATER = 1.0

/** What a chapter's menu can do. */
enum class ChapterChange { MoveEarlier, MoveLater, Unpublish, Delete }

/** What came of it. */
enum class ChapterChangeAnswer {
    /** The list now stands as asked. */
    Done,

    /** This account can't change chapters now. */
    NotActive,

    /** Another device changed the list first. */
    OutOfDate,

    /** Anything else: try again. */
    Failed,
}

/** The database's answer. */
@Serializable
private data class ChangeRow(val outcome: String) {
    fun toAnswer(): ChapterChangeAnswer = when (outcome) {
        // Already at the end of the list: nothing to move, and nothing to say.
        "ok", "at_edge" -> ChapterChangeAnswer.Done
        "not_active" -> ChapterChangeAnswer.NotActive
        "not_found", "wrong_state" -> ChapterChangeAnswer.OutOfDate
        else -> ChapterChangeAnswer.Failed
    }
}

/** Changes the member's own chapters. */
class ChapterListRepository(private val calls: DatabaseCalls) {
    /** Carries out [change] on chapter [code]. A deleted chapter can be restored for 30 days. */
    suspend fun carryOut(code: String, change: ChapterChange): ChapterChangeAnswer = when (change) {
        ChapterChange.MoveEarlier -> move(code, EARLIER)
        ChapterChange.MoveLater -> move(code, LATER)
        ChapterChange.Unpublish ->
            send(UnpublishChapterRpc.NAME, UnpublishChapterRpc.Args(code), UnpublishChapterRpc.Args.serializer())
        ChapterChange.Delete ->
            send(DeleteChapterRpc.NAME, DeleteChapterRpc.Args(code), DeleteChapterRpc.Args.serializer())
    }

    private suspend fun move(code: String, direction: Double): ChapterChangeAnswer =
        send(MoveChapterRpc.NAME, MoveChapterRpc.Args(code, direction), MoveChapterRpc.Args.serializer())

    /** One call to a function that answers {"outcome": …}. */
    private suspend fun <A> send(name: String, args: A, argsSerializer: KSerializer<A>): ChapterChangeAnswer =
        when (val answer = calls.call(name, args, argsSerializer, ChangeRow.serializer())) {
            is DataResult.Success -> answer.value.toAnswer()
            is DataResult.Failure -> ChapterChangeAnswer.Failed
        }
}
