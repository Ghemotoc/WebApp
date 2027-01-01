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
import tech.ghemotoc.core.database.ParagraphCommentsRpc
import tech.ghemotoc.core.database.PostCommentRpc
import tech.ghemotoc.core.database.PostParagraphCommentRpc
import tech.ghemotoc.core.database.PostPassageCommentRpc
import tech.ghemotoc.core.database.ReactToCommentRpc
import tech.ghemotoc.core.database.ReactionKind
import tech.ghemotoc.core.database.RestoreCommentRpc
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.call
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.forums.orNotFound
import tech.ghemotoc.ui.notes.ChosenWords

/**
 * The chapter the comments are about, by the addresses the website uses.
 *
 * @property place one paragraph, whose notes these are; null for the whole chapter's comments.
 */
data class CommentedChapter(val storySlug: String, val chapterCode: String, val place: CommentPlace? = null)

/** The orders the comments can stand in. */
enum class CommentOrder { Newest, Oldest }

/**
 * A comment on its way.
 *
 * @property replyTo the comment it answers, or null.
 * @property words the words of the paragraph it is on, or null for the whole of it.
 */
data class NewComment(val body: String, val isSpoiler: Boolean = false, val replyTo: String? = null, val words: ChosenWords? = null)

/** The comments. */
class CommentRepository(private val calls: DatabaseCalls) {
    /** One page. @param after the last comment shown, to go on from, or null for the first page. */
    suspend fun page(chapter: CommentedChapter, order: CommentOrder, after: CommentAnswer? = null): DataResult<CommentsAnswer> =
        if (chapter.place == null) chapterPage(chapter, order, after) else notes(chapter)

    /** The notes on one paragraph, newest first. They come at once, a hundred at most. */
    private suspend fun notes(chapter: CommentedChapter): DataResult<CommentsAnswer> = calls.call(
        ParagraphCommentsRpc.NAME,
        // Without a number the database sends the notes on an earlier version.
        ParagraphCommentsRpc.Args((chapter.place as? CommentPlace.Paragraph)?.number?.toDouble(), chapter.chapterCode, chapter.storySlug),
        ParagraphCommentsRpc.Args.serializer(),
        CommentsAnswer.serializer().nullable,
    ).orNotFound().map { it.copy(hasMore = false) }

    private suspend fun chapterPage(
        chapter: CommentedChapter,
        order: CommentOrder,
        after: CommentAnswer?,
    ): DataResult<CommentsAnswer> = calls.call(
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

    /** Posts a comment, a note or a reply; the answer is its ID. */
    suspend fun post(chapter: CommentedChapter, comment: NewComment): DataResult<PostedComment> {
        val block = (chapter.place as? CommentPlace.Paragraph)?.number?.toDouble()
        return when {
            // A reply is on whatever the comment it answers is on.
            block == null || comment.replyTo != null -> postOnChapter(chapter, comment)
            comment.words == null -> postOnParagraph(chapter, comment, block)
            else -> postOnWords(chapter, comment, block, comment.words)
        }
    }

    private suspend fun postOnParagraph(chapter: CommentedChapter, comment: NewComment, block: Double) = calls.call(
        PostParagraphCommentRpc.NAME,
        PostParagraphCommentRpc.Args(block, comment.body, chapter.chapterCode, comment.isSpoiler, chapter.storySlug),
        PostParagraphCommentRpc.Args.serializer(),
        PostedComment.serializer(),
    )

    private suspend fun postOnWords(chapter: CommentedChapter, comment: NewComment, block: Double, words: ChosenWords) = calls.call(
        PostPassageCommentRpc.NAME,
        PostPassageCommentRpc.Args(
            body = comment.body,
            chapterCode = chapter.chapterCode,
            endBlock = block,
            endOffset = words.end.toDouble(),
            isSpoiler = comment.isSpoiler,
            quote = words.text,
            startBlock = block,
            startOffset = words.start.toDouble(),
            storySlug = chapter.storySlug,
        ),
        PostPassageCommentRpc.Args.serializer(),
        PostedComment.serializer(),
    )

    private suspend fun postOnChapter(chapter: CommentedChapter, comment: NewComment) = calls.call(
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
