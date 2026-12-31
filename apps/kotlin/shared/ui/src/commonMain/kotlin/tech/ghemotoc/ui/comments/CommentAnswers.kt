/*
 * What the database says about a chapter's comments (S1-E16-36; the website's
 * src/features/comments/api/comments.ts).
 * Who calls it: CommentRepository reads them, the loader keeps them, the screen draws them.
 * What it calls next: nothing. CommentsLoaderTest covers the small rules.
 */
package tech.ghemotoc.ui.comments

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.intOrNull
import tech.ghemotoc.core.database.ReactionKind
import tech.ghemotoc.ui.covers.coverWriterName

/** What a reader sees in a comment's place. */
@Serializable
enum class CommentState {
    /** Its words. */
    @SerialName("live") Live,

    /** Hidden by the moderation team: only its writer still sees the words. */
    @SerialName("hidden") Hidden,

    /** Taken away by the moderation team; the replies keep its place. */
    @SerialName("removed") Removed,

    /** Deleted; the replies keep its place. */
    @SerialName("deleted") Deleted,
}

/** Who wrote a comment. The database never sends a user ID (CLAUDE.md rule 15). */
@Serializable
data class CommentPerson(val handle: String, @SerialName("display_name") val displayName: String? = null) {
    /** The pen name, or the username with its @. */
    val shownName: String get() = coverWriterName(handle, displayName ?: handle)
}

/** The reactions to a comment. @property mine this reader's own, or null. */
@Serializable
data class CommentReactions(val counts: Map<ReactionKind, Int> = emptyMap(), val mine: ReactionKind? = null)

/** The words of the chapter a comment is about. */
@Serializable
data class CommentQuote(val text: String)

/** The part of the chapter a comment is on. */
sealed interface CommentPlace {
    /** A paragraph, counted from 1. */
    data class Paragraph(val number: Int) : CommentPlace

    /** A paragraph the writer has changed since. */
    data object Earlier : CommentPlace
}

/**
 * One comment or reply.
 *
 * @property isWriter its writer wrote the story.
 * @property body the words, or null where only the place is left.
 * @property replies the answers, oldest first; a reply never has any.
 * @property paragraph a number, "earlier" or null; read it through [place].
 */
@Serializable
data class CommentAnswer(
    val id: String,
    val author: CommentPerson,
    @SerialName("is_writer") val isWriter: Boolean = false,
    @SerialName("is_mine") val isMine: Boolean = false,
    @SerialName("created_at") val createdAt: String,
    @SerialName("is_spoiler") val isSpoiler: Boolean = false,
    val state: CommentState = CommentState.Live,
    val body: String? = null,
    @SerialName("can_delete") val canDelete: Boolean = false,
    val reactions: CommentReactions = CommentReactions(),
    @SerialName("downvoted_by_me") val isDownvotedByMe: Boolean = false,
    val quote: CommentQuote? = null,
    val replies: List<CommentAnswer> = emptyList(),
    private val paragraph: JsonElement? = null,
) {
    /** The paragraph it is on today, or null for the whole chapter. */
    val place: CommentPlace?
        get() {
            val value = paragraph as? JsonPrimitive ?: return null
            value.intOrNull?.let { return CommentPlace.Paragraph(it) }
            return CommentPlace.Earlier.takeIf { value.contentOrNull == "earlier" }
        }

    /** True while there are words to read, react to and report. */
    val hasWords: Boolean get() = body != null && (state == CommentState.Live || state == CommentState.Hidden)
}

/**
 * One page of a chapter's comments.
 *
 * @property isOn the writer takes comments on this story.
 * @property mayComment false when only the writer's followers may, and this reader isn't one.
 * @property pausedUntil when new comments open again, or null while they are open.
 * @property canResume this reader is the writer, who may open them now.
 * @property total every comment and reply this reader may read.
 */
@Serializable
data class CommentsAnswer(
    @SerialName("comments_enabled") val isOn: Boolean = true,
    @SerialName("audience_allows_me") val mayComment: Boolean = true,
    @SerialName("comments_paused_until") val pausedUntil: String? = null,
    @SerialName("can_resume_comments") val canResume: Boolean = false,
    val total: Int = 0,
    @SerialName("has_more") val hasMore: Boolean = false,
    val comments: List<CommentAnswer> = emptyList(),
) {
    /** The comment or reply with [id], or null when it isn't among those read. */
    fun find(id: String): CommentAnswer? = comments.flatMap { listOf(it) + it.replies }.firstOrNull { it.id == id }

    /** The page with [edit] applied to the comment or reply with [id]. */
    fun changing(id: String, edit: (CommentAnswer) -> CommentAnswer): CommentsAnswer = copy(
        comments = comments.map { comment ->
            if (comment.id == id) return@map edit(comment)
            comment.copy(replies = comment.replies.map { if (it.id == id) edit(it) else it })
        },
    )
}

/** A comment that was posted. */
@Serializable
data class PostedComment(val id: String)

/** What the database says after "Resume now". */
@Serializable
data class ResumeAnswer(val outcome: String? = null)
