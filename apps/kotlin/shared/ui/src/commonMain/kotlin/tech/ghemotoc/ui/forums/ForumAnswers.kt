/*
 * What the database answers about forums (S1-E16-24; the website's src/features/forums/api/).
 * Who calls it: ForumRepository reads them; the forum screens draw them.
 * What it calls next: nothing. ForumRulesTest covers the functions here.
 *
 * No user ID ever comes with a thread or a post, and the posts of a blocked person are left out by
 * the database itself.
 */
package tech.ghemotoc.ui.forums

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import tech.ghemotoc.core.database.ForumIndexRpc
import tech.ghemotoc.ui.covers.coverWriterName

/** Who wrote something. A closed account has nobody here. */
@Serializable
data class ForumPerson(val handle: String, @SerialName("display_name") val displayName: String? = null) {
    /** The pen name, or "@username". */
    val shownName: String get() = coverWriterName(handle, displayName ?: handle)
}

/**
 * One forum of the list.
 *
 * @property newCount how many of its threads hold something new for the member.
 * @property parentSlug the category or forum it stands in, or null for a category.
 * @property icon the name of its icon (S1-E20-28), which only a forum of the first level shows.
 */
data class ForumRow(
    val slug: String,
    val name: String,
    val description: String,
    val level: Int,
    val icon: String? = null,
    val threadCount: Int,
    val newCount: Int,
    val parentSlug: String?,
) {
    /** True for a category: it groups forums and holds no threads. */
    val isCategory: Boolean get() = level == 0
}

/** A thread the member follows. @property firstUnreadPost null when they have read it all. */
@Serializable
data class FollowedThreadAnswer(
    val title: String,
    val number: Long,
    @SerialName("first_unread_post") val firstUnreadPost: Int? = null,
    @SerialName("new_count") val newCount: Int = 0,
    @SerialName("last_post_at") val lastPostAt: String? = null,
)

/** One thread of a forum's list. */
@Serializable
data class ThreadRowAnswer(
    val number: Long,
    val title: String,
    val author: ForumPerson? = null,
    @SerialName("reply_count") val replyCount: Int = 0,
    @SerialName("last_post_at") val lastPostAt: String? = null,
    @SerialName("is_unread") val isUnread: Boolean = false,
    @SerialName("first_unread_post") val firstUnreadPost: Int? = null,
    @SerialName("is_sticky") val isPinned: Boolean = false,
    @SerialName("is_locked") val isLocked: Boolean = false,
)

/** A page of a forum's threads. @property total counts the pinned ones too. */
@Serializable
data class ThreadListAnswer(
    val threads: List<ThreadRowAnswer> = emptyList(),
    @SerialName("has_more") val hasMore: Boolean = false,
    val total: Int = 0,
)

/** The space a thread belongs to. */
@Serializable
data class ThreadSpace(val slug: String, val name: String)

/** The thread that goes on where a locked one stopped. */
@Serializable
data class NextThread(val number: Long, val title: String)

/** Why and since when nobody can reply. */
@Serializable
data class ThreadLock(
    @SerialName("locked_at") val lockedAt: String? = null,
    val reason: String? = null,
    val next: NextThread? = null,
)

/**
 * A thread with posts the member hasn't read: one line of "New since the last visit" (S1-E16-110;
 * the website's NewForYou). @property newCount how many posts are new.
 */
@Serializable
data class NewThreadAnswer(
    val number: Long,
    val title: String,
    @SerialName("forum_name") val forumName: String? = null,
    @SerialName("new_count") val newCount: Int = 0,
    @SerialName("last_post_at") val lastPostAt: String? = null,
)

/** The reply that answered the question. */
@Serializable
data class ThreadAnswerMark(val number: Int)

/** The facts of one thread. @property id only for a report. */
@Serializable
data class ThreadHeader(
    val id: String,
    val number: Long,
    val title: String,
    @SerialName("forum_slug") val forumSlug: String,
    val space: ThreadSpace? = null,
    val author: ForumPerson? = null,
    @SerialName("is_mine") val isMine: Boolean = false,
    @SerialName("is_following") val isFollowing: Boolean = false,
    val state: String = "live",
    @SerialName("reply_count") val replyCount: Int = 0,
    @SerialName("last_post_number") val lastPostNumber: Int = 0,
    @SerialName("first_unread_post") val firstUnreadPost: Int? = null,
    val lock: ThreadLock? = null,
    @SerialName("can_reply") val canReply: Boolean = false,
)

/** What one post quotes. @property body null once the quoted post is gone. */
@Serializable
data class QuoteAnswer(
    val number: Int,
    val author: ForumPerson? = null,
    val state: String = "live",
    val body: String? = null,
)

/** The votes of a post. Downvotes are never counted here: only moderators see them. */
@Serializable
data class VotesAnswer(
    val up: Int = 0,
    val mine: String? = null,
    @SerialName("can_vote") val canVote: Boolean = false,
)

/** One post. @property state live, hidden, removed or deleted. */
@Serializable
data class PostAnswer(
    val id: String,
    val number: Int,
    val author: ForumPerson? = null,
    @SerialName("is_mine") val isMine: Boolean = false,
    @SerialName("created_at") val createdAt: String,
    @SerialName("edited_at") val editedAt: String? = null,
    val state: String = "live",
    val body: String? = null,
    val quotes: List<QuoteAnswer> = emptyList(),
    @SerialName("can_edit") val canEdit: Boolean = false,
    @SerialName("can_delete") val canDelete: Boolean = false,
    @SerialName("is_answer") val isAnswer: Boolean = false,
    /** The member started the thread and may mark this reply as the one that answered it. */
    @SerialName("can_mark_answer") val canMarkAnswer: Boolean = false,
    @SerialName("hidden_by") val hiddenBy: String? = null,
    val votes: VotesAnswer? = null,
) {
    /** True while its words can be read, also a hidden post by its own writer. */
    val hasWords: Boolean get() = !body.isNullOrBlank() && state != DELETED && state != REMOVED
}

internal const val DELETED = "deleted"
internal const val REMOVED = "removed"
internal const val HIDDEN = "hidden"

/** A thread and the posts read so far. */
@Serializable
data class ThreadAnswer(
    val thread: ThreadHeader,
    val posts: List<PostAnswer> = emptyList(),
    @SerialName("has_more") val hasMore: Boolean = false,
    @SerialName("more_for_members") val moreForMembers: Boolean = false,
)

/** One thread or post a search found. */
@Serializable
data class FoundPostAnswer(
    val kind: String,
    @SerialName("thread_number") val threadNumber: Long,
    @SerialName("thread_title") val threadTitle: String,
    @SerialName("forum_name") val forumName: String? = null,
    @SerialName("post_number") val postNumber: Int? = null,
    val author: ForumPerson? = null,
    @SerialName("created_at") val createdAt: String? = null,
    @SerialName("reply_count") val replyCount: Int = 0,
    val snippet: String? = null,
) {
    /** True for a thread whose title matches; false for one post. */
    val isThread: Boolean get() = kind == "thread"

    /** Tells two results of one search apart. */
    val id: String get() = "$threadNumber-$postNumber-$kind"
}

/** A page of what a search found. @property total null past the last page. */
@Serializable
data class FoundPostsAnswer(
    val results: List<FoundPostAnswer> = emptyList(),
    val total: Int? = null,
)

/** Where a new thread stands. */
@Serializable
data class StartedThread(@SerialName("thread_number") val number: Long)

/** The number of a new reply. */
@Serializable
data class SentReply(@SerialName("post_number") val number: Int)

/**
 * The forums in reading order: each category, the forums in it and their subforums, by the place
 * staff gave them.
 */
fun forumsInOrder(rows: List<ForumIndexRpc.Row>, newCounts: Map<String, Int> = emptyMap()): List<ForumRow> {
    val byParent = rows.filter { it.slug != null && it.name != null }.groupBy { it.parentId }
    // Pinned categories come first, then the ones staff put first.
    val order = compareBy<ForumIndexRpc.Row>({ it.isPinned != true }, { it.position ?: 0.0 }, { it.slug })
    fun under(parentId: String?, parentSlug: String?, level: Int): List<ForumRow> =
        byParent[parentId].orEmpty().sortedWith(order).flatMap { row ->
            listOf(row.toForumRow(parentSlug, level, newCounts)) + under(row.id, row.slug, level + 1)
        }
    return under(parentId = null, parentSlug = null, level = 0)
}

/** The row as the screens use it. */
private fun ForumIndexRpc.Row.toForumRow(parentSlug: String?, level: Int, newCounts: Map<String, Int>) = ForumRow(
    slug = slug.orEmpty(),
    name = name.orEmpty(),
    description = description.orEmpty(),
    level = level,
    icon = icon,
    threadCount = threadCount?.toInt() ?: 0,
    newCount = newCounts[slug] ?: 0,
    parentSlug = parentSlug,
)
