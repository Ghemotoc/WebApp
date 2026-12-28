/*
 * Reads and changes a chapter's comments (S1-E16-36; the website's src/features/comments/api/).
 * Who calls it: CommentsLoader, and the reader for the number of comments.
 * What it calls next: the same database functions as the website. They decide who may read, write,
 * react and delete, and they leave out whoever this reader blocked; nothing here is logged
 * (CLAUDE.md rule 12).
 */
package tech.ghemotoc.ui.comments

import kotlinx.serialization.builtins.nullable
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.encodeToJsonElement
import kotlinx.serialization.json.put
import tech.ghemotoc.core.database.ChapterCommentsRpc
import tech.ghemotoc.core.database.DeleteCommentRpc
import tech.ghemotoc.core.database.DownvoteCommentRpc
import tech.ghemotoc.core.database.EndMyCommentPauseRpc
import tech.ghemotoc.core.database.PostCommentRpc
import tech.ghemotoc.core.database.ReactToCommentRpc
import tech.ghemotoc.core.database.ReactionKind
import tech.ghemotoc.core.database.RestoreCommentRpc
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.call
import tech.ghemotoc.ui.forums.orNotFound

/** The chapter the comments are about, by the addresses the website uses. */
data class CommentedChapter(val storySlug: String, val chapterCode: String)

/** The orders the comments can stand in. */
enum class CommentOrder { Newest, Oldest }

/** A comment on its way. @property replyTo the comment it answers, or null. */
data class NewComment(val body: String, val isSpoiler: Boolean = false, val replyTo: String? = null)

/** The comments. */
class CommentRepository(private val calls: DatabaseCalls) {
    /** One page. @param after the last comment shown, to go on from, or null for the first page. */
    suspend fun page(chapter: CommentedChapter, order: CommentOrder, after: CommentAnswer? = null): DataResult<CommentsAnswer> = calls.call(
        ChapterCommentsRpc.NAME,
        ChapterCommentsRpc.Args(
            chapterCode = chapter.chapterCode,
            oldestFirst = order == CommentOrder.Oldest,
            pageAfter = after?.createdAt,
            storySlug = chapter.storySlug,
        ),
        ChapterCommentsRpc.Args.serializer(),
        CommentsAnswer.serializer().nullable,
    ).orNotFound()

    /** Posts a comment or a reply; the answer is its ID. */
    suspend fun post(chapter: CommentedChapter, comment: NewComment): DataResult<PostedComment> = calls.call(
        PostCommentRpc.NAME,
        PostCommentRpc.Args(comment.body, chapter.chapterCode, comment.isSpoiler, comment.replyTo, chapter.storySlug),
        PostCommentRpc.Args.serializer(),
        PostedComment.serializer(),
    )

    /** Deletes a comment; for ten minutes it can come back. */
    suspend fun delete(commentId: String): DataResult<Boolean> =
        calls.call(DeleteCommentRpc.NAME, DeleteCommentRpc.Args(commentId), DeleteCommentRpc.Args.serializer(), DeleteCommentRpc.result)

    /** Brings back a comment deleted a moment ago. */
    suspend fun restore(commentId: String): DataResult<Boolean> =
        calls.call(RestoreCommentRpc.NAME, RestoreCommentRpc.Args(commentId), RestoreCommentRpc.Args.serializer(), RestoreCommentRpc.result)

    /**
     * Reacts to a comment. @param kind the reaction, or null to take it back.
     *
     * The generated Args can't hold a null here, and the database needs to see it.
     */
    suspend fun react(commentId: String, kind: ReactionKind?): DataResult<CommentReactions> {
        val args = buildJsonObject {
            put("comment_id", commentId)
            put("wanted_kind", DataJson.encodeToJsonElement(kind))
        }
        return calls.call(ReactToCommentRpc.NAME, args, CommentReactions.serializer())
    }

    /** Downvotes a comment or takes that back. Only moderators see it. */
    suspend fun downvote(commentId: String, isWanted: Boolean): DataResult<Boolean> = calls.call(
        DownvoteCommentRpc.NAME,
        DownvoteCommentRpc.Args(commentId, isWanted),
        DownvoteCommentRpc.Args.serializer(),
        DownvoteCommentRpc.result,
    )

    /** The writer opens new comments again before their pause ends. */
    suspend fun resume(storySlug: String): DataResult<ResumeAnswer> = calls.call(
        EndMyCommentPauseRpc.NAME,
        EndMyCommentPauseRpc.Args(storySlug),
        EndMyCommentPauseRpc.Args.serializer(),
        ResumeAnswer.serializer(),
    )
}
