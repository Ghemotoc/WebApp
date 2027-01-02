/*
 * The comments readers wrote under the member's own chapters, a page at a time (S1-E16-102; the
 * website's /write/comments, src/features/writing/api/chapterComments.ts, GAPS-5).
 * Who calls it: the Comments on the chapters screen in :shared:ui, through GhemotocBackend.readerComments.
 * What it calls next: my_chapter_comments(), which holds every rule: only the caller's own chapters,
 * and no deleted, blocked or moderated comment.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import tech.ghemotoc.core.database.MyChapterCommentsRpc

/** One comment. @property isShortened true when the words are cut; the chapter holds the rest. */
@Serializable
data class ReaderComment(
    val id: String,
    @SerialName("display_name") val displayName: String,
    val handle: String,
    @SerialName("story_slug") val storySlug: String,
    @SerialName("story_title") val storyTitle: String,
    @SerialName("chapter_code") val chapterCode: String,
    @SerialName("chapter_position") val chapterPosition: Int,
    val body: String,
    @SerialName("is_shortened") val isShortened: Boolean = false,
    @SerialName("created_at") val createdAt: String,
)

/** One of the writer's stories to pick from. */
@Serializable
data class CommentedStory(val slug: String, val title: String)

/** One page of the list, newest first. @property hasMore older comments are left. */
@Serializable
data class ReaderCommentsPage(
    val stories: List<CommentedStory> = emptyList(),
    val comments: List<ReaderComment> = emptyList(),
    @SerialName("has_more") val hasMore: Boolean = false,
)

/** Reads the comments on the writer's chapters. */
class ReaderCommentsRepository(private val calls: DatabaseCalls) {
    /**
     * One page of comments.
     *
     * @param after the oldest comment shown so far, or null for the first page. Its time and ID
     *   together say where the next page starts, so two written at one moment are both kept.
     * @param storySlug one of the writer's stories, or null for every story.
     */
    suspend fun page(after: ReaderComment?, storySlug: String?): DataResult<ReaderCommentsPage> =
        calls.call(
            MyChapterCommentsRpc.NAME,
            MyChapterCommentsRpc.Args(olderThan = after?.createdAt, olderThanId = after?.id, onlyStorySlug = storySlug),
            MyChapterCommentsRpc.Args.serializer(),
            ReaderCommentsPage.serializer(),
        )
}
