/*
 * Reads and changes forums, threads and posts (S1-E16-24; the website's src/features/forums/api/).
 * Who calls it: the loaders in ui/forums, and a space's page for its threads.
 * What it calls next: the same database functions as the website. They decide what this member sees
 * and may do, and they leave out whoever they blocked; nothing here is logged (CLAUDE.md rule 12).
 */
package tech.ghemotoc.ui.forums

import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.nullable
import kotlinx.serialization.builtins.serializer
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.put
import tech.ghemotoc.core.database.DeleteForumPostRpc
import tech.ghemotoc.core.database.EditForumPostRpc
import tech.ghemotoc.core.database.FollowForumThreadRpc
import tech.ghemotoc.core.database.ForumIndexRpc
import tech.ghemotoc.core.database.ForumNewForYouRpc
import tech.ghemotoc.core.database.ForumPostingRulesRpc
import tech.ghemotoc.core.database.ForumThreadListRpc
import tech.ghemotoc.core.database.ForumThreadRpc
import tech.ghemotoc.core.database.MarkForumThreadAnswerRpc
import tech.ghemotoc.core.database.MarkForumThreadReadRpc
import tech.ghemotoc.core.database.MarkForumsReadRpc
import tech.ghemotoc.core.database.MyFollowedThreadsRpc
import tech.ghemotoc.core.database.RecordForumThreadViewRpc
import tech.ghemotoc.core.database.ReplyToForumThreadRpc
import tech.ghemotoc.core.database.SearchForumPostsRpc
import tech.ghemotoc.core.database.StartForumThreadRpc
import tech.ghemotoc.core.database.VoteForumPostRpc
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.call
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.state.Listed

/** The orders a forum's threads can stand in. @property key what the database calls it. */
enum class ThreadOrder(val key: String) { Latest("latest"), Newest("newest"), Replies("replies") }

/** The orders of what a search found. @property key what the database calls it. */
enum class FoundOrder(val key: String) { Best("best"), Newest("newest"), Replies("replies") }

/** How many posts the database sends at once. */
internal const val POSTS_A_PAGE = 20

/** The forums. @param language the interface's, for the forums' names. */
class ForumRepository(private val calls: DatabaseCalls, private val language: String) {
    // ---- Lists ----

    /** Every forum outside the spaces. @param newCounts how many threads are new in each. */
    suspend fun forums(newCounts: Map<String, Int> = emptyMap()): DataResult<List<ForumRow>> = calls.call(
        ForumIndexRpc.NAME,
        ForumIndexRpc.Args(language),
        ForumIndexRpc.Args.serializer(),
        ForumIndexRpc.result,
    ).map { forumsInOrder(it, newCounts) }

    /** How many threads are new for this member, by the forum's address. */
    suspend fun newCounts(): Map<String, Int> = newThreadCounts(calls)

    /** The threads with posts this member hasn't read, the latest first, as the website lists them. */
    suspend fun newForYou(howMany: Int): DataResult<List<NewThreadAnswer>> = calls.call(
        ForumNewForYouRpc.NAME,
        ForumNewForYouRpc.Args(howMany = howMany.toDouble(), languageCode = language),
        ForumNewForYouRpc.Args.serializer(),
        ListSerializer(NewThreadAnswer.serializer()),
    )

    /** The threads this member follows, the latest post first. */
    suspend fun followed(howMany: Int): DataResult<List<FollowedThreadAnswer>> = calls.call(
        MyFollowedThreadsRpc.NAME,
        MyFollowedThreadsRpc.Args(howMany = howMany.toDouble()),
        MyFollowedThreadsRpc.Args.serializer(),
        ListSerializer(FollowedThreadAnswer.serializer()),
    )

    /** A page of a forum's threads after [skip] that aren't pinned, or NotFound. */
    suspend fun threads(forumSlug: String, order: ThreadOrder, skip: Int): DataResult<ThreadListAnswer> = calls.call(
        ForumThreadListRpc.NAME,
        ForumThreadListRpc.Args(forumSlug = forumSlug, skip = skip.toDouble(), sort = order.key),
        ForumThreadListRpc.Args.serializer(),
        ThreadListAnswer.serializer().nullable,
    ).orNotFound()

    /** The threads and posts with [term] in them. @param forumSlug only this forum, or null for each one. */
    suspend fun search(term: String, forumSlug: String?, order: FoundOrder, skip: Int): DataResult<Listed<FoundPostAnswer>> =
        calls.call(
            SearchForumPostsRpc.NAME,
            SearchForumPostsRpc.Args(
                forumSlug = forumSlug,
                languageCode = language,
                skip = skip.toDouble(),
                sort = order.key,
                term = term,
            ),
            SearchForumPostsRpc.Args.serializer(),
            FoundPostsAnswer.serializer(),
        ).map { Listed(it.total ?: (skip + it.results.size), it.results) }

    /** What the forum asks of a first post, or null when it asks for nothing. */
    suspend fun postingRules(forumSlug: String): DataResult<PostingRules?> = calls.call(
        ForumPostingRulesRpc.NAME,
        ForumPostingRulesRpc.Args(forumSlug, language),
        ForumPostingRulesRpc.Args.serializer(),
        PostingRules.serializer().nullable,
    )

    /** Marks every thread of the forum as read. */
    suspend fun markForumRead(forumSlug: String): DataResult<Unit> =
        calls.call(MarkForumsReadRpc.NAME, MarkForumsReadRpc.Args(forumSlug), MarkForumsReadRpc.Args.serializer(), MarkForumsReadRpc.result)

    // ---- One thread ----

    /**
     * A thread and its posts after number [after].
     *
     * @param upTo reads at least up to this post, or null for the usual page.
     */
    suspend fun thread(number: Long, after: Int = 0, upTo: Int? = null): DataResult<ThreadAnswer> = calls.call(
        ForumThreadRpc.NAME,
        ForumThreadRpc.Args(afterPost = after.toDouble(), threadNumber = number.toDouble(), upToPost = upTo?.toDouble()),
        ForumThreadRpc.Args.serializer(),
        ThreadAnswer.serializer().nullable,
    ).orNotFound()

    /** Starts a thread; the answer says where it stands. */
    suspend fun startThread(forumSlug: String, title: String, body: String): DataResult<StartedThread> = calls.call(
        StartForumThreadRpc.NAME,
        StartForumThreadRpc.Args(body = body, forumSlug = forumSlug, title = title),
        StartForumThreadRpc.Args.serializer(),
        StartedThread.serializer(),
    )

    /** Adds a reply. @param quotedPostId the post it answers, or null. */
    suspend fun reply(number: Long, body: String, quotedPostId: String?): DataResult<SentReply> = calls.call(
        ReplyToForumThreadRpc.NAME,
        ReplyToForumThreadRpc.Args(body = body, quotedPosts = listOfNotNull(quotedPostId), threadNumber = number.toDouble()),
        ReplyToForumThreadRpc.Args.serializer(),
        SentReply.serializer(),
    )

    /** Changes the member's own post. @param title the thread's new title, only with its first post. */
    suspend fun editPost(postId: String, body: String, title: String? = null): DataResult<JsonElement> = calls.call(
        EditForumPostRpc.NAME,
        EditForumPostRpc.Args(body = body, postId = postId, title = title),
        EditForumPostRpc.Args.serializer(),
        EditForumPostRpc.result,
    )

    /** Deletes the member's own post; its number stays. */
    suspend fun deletePost(postId: String): DataResult<DeletedPost> = calls.call(
        DeleteForumPostRpc.NAME,
        DeleteForumPostRpc.Args(postId),
        DeleteForumPostRpc.Args.serializer(),
        DeletedPost.serializer(),
    )

    /**
     * Votes on a post. @param vote "up", "down" or null to take the vote back.
     *
     * The generated Args leave a null out, and here the database needs to see it.
     */
    suspend fun vote(postId: String, vote: String?): DataResult<String?> {
        val args = buildJsonObject {
            put("post_id", postId)
            put("vote", vote)
        }
        return calls.call(VoteForumPostRpc.NAME, args, String.serializer().nullable)
    }

    /**
     * The thread's starter marks the reply that answered it. The database refuses anybody else.
     *
     * @param postNumber the reply, or null to take the mark away (the database's own default).
     */
    suspend fun markAnswer(number: Long, postNumber: Int?): DataResult<JsonElement> = calls.call(
        MarkForumThreadAnswerRpc.NAME,
        MarkForumThreadAnswerRpc.Args(threadNumber = number.toDouble(), postNumber = postNumber?.toDouble()),
        MarkForumThreadAnswerRpc.Args.serializer(),
        MarkForumThreadAnswerRpc.result,
    )

    /** Follows the thread or stops. */
    suspend fun follow(number: Long, wanted: Boolean): DataResult<Boolean> = calls.call(
        FollowForumThreadRpc.NAME,
        FollowForumThreadRpc.Args(threadNumber = number.toDouble(), wanted = wanted),
        FollowForumThreadRpc.Args.serializer(),
        FollowForumThreadRpc.result,
    )

    /** The member has read the thread up to this post. */
    suspend fun markRead(number: Long, upToPost: Int): DataResult<Unit> = calls.call(
        MarkForumThreadReadRpc.NAME,
        MarkForumThreadReadRpc.Args(threadNumber = number.toDouble(), upToPost = upToPost.toDouble()),
        MarkForumThreadReadRpc.Args.serializer(),
        MarkForumThreadReadRpc.result,
    )

    /** Counts that the thread was opened: a total, never who opened it. */
    suspend fun recordView(number: Long): DataResult<Boolean> = calls.call(
        RecordForumThreadViewRpc.NAME,
        RecordForumThreadViewRpc.Args(number.toDouble()),
        RecordForumThreadViewRpc.Args.serializer(),
        RecordForumThreadViewRpc.result,
    )
}

/** The database answers nothing for what isn't there or isn't for this reader. */
internal fun <T : Any> DataResult<T?>.orNotFound(): DataResult<T> = when (this) {
    is DataResult.Failure -> this
    is DataResult.Success -> value?.let { DataResult.Success(it) } ?: DataResult.Failure(DataProblem.NotFound)
}
