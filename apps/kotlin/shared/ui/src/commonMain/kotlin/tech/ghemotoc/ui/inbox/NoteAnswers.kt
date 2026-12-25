/*
 * What my_notifications() answers (S1-E16-23; the website's src/features/notifications/api/).
 * Who calls it: InboxRepository reads it; noteText() turns one note into words.
 * What it calls next: nothing.
 *
 * Every part besides the kind may be missing: it depends on the kind, and on whether the story,
 * the space or the page is still there. A newer kind than this version of the app knows is left out.
 */
package tech.ghemotoc.ui.inbox

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.intOrNull

/** One page of notes, the newest first. @property unread how many are new in the whole list. */
@Serializable
data class NotesAnswer(
    val unread: Int = 0,
    @SerialName("has_more") val hasMore: Boolean = false,
    val notifications: List<NoteAnswer> = emptyList(),
)

/** One note. @property at when it last changed, which the next page is asked with. */
@Serializable
data class NoteAnswer(
    val id: String,
    val kind: String,
    val at: String,
    @SerialName("is_read") val isRead: Boolean = false,
    val actors: List<NotePerson> = emptyList(),
    @SerialName("actor_count") val actorCount: Int = 0,
    val story: NoteStory? = null,
    val chapter: NoteChapter? = null,
    @SerialName("comment_place") val commentPlace: JsonPrimitive? = null,
    @SerialName("comment_id") val commentId: String? = null,
    val decision: String? = null,
    val item: NoteItem? = null,
    val statement: NoteStatement? = null,
    val outcome: String? = null,
    @SerialName("report_reference") val reportReference: String? = null,
    val appeal: NoteAppeal? = null,
    val mail: NoteMail? = null,
    val space: NoteSpace? = null,
    @SerialName("change_request") val changeRequest: NoteChangeRequest? = null,
    @SerialName("staff_change") val storyChange: NoteStoryChange? = null,
    @SerialName("profile_change") val profileChange: NoteProfileChange? = null,
    @SerialName("data_request") val dataRequest: NoteDataRequest? = null,
    @SerialName("landing_page") val landingPage: NoteLandingPage? = null,
    @SerialName("live_session") val liveSession: NoteLiveSession? = null,
    @SerialName("forum_thread") val forumThread: NoteForumThread? = null,
    @SerialName("writer_rank") val writerRank: String? = null,
    @SerialName("own_handle") val ownHandle: String? = null,
)

/** Someone who did it. */
@Serializable
data class NotePerson(val handle: String, @SerialName("display_name") val displayName: String)

/** The story, by its address and title. */
@Serializable
data class NoteStory(val slug: String, val title: String)

/** The chapter. @property kindNumber its number among the chapters, or null for a prologue and the like. */
@Serializable
data class NoteChapter(
    val code: String,
    val title: String? = null,
    val position: Int = 0,
    val kind: String? = null,
    @SerialName("kind_number") val kindNumber: Int? = null,
)

/** What a decision is about. */
@Serializable
data class NoteItem(@SerialName("item_type") val itemType: String, val address: String? = null)

/** The reasons sent with a decision. */
@Serializable
data class NoteStatement(
    val reference: String,
    val action: String,
    @SerialName("is_automatic") val isAutomatic: Boolean = false,
)

/** An appeal and how it ended. */
@Serializable
data class NoteAppeal(
    val reference: String,
    val outcome: String,
    @SerialName("statement_reference") val statementReference: String,
)

/** An answer from the moderators. */
@Serializable
data class NoteMail(val reference: String, val subject: String? = null)

/** A space, while the reader may see it. */
@Serializable
data class NoteSpace(val slug: String, val name: String)

/** What a moderator asked the member to change. @property item "signature" or a space's banner. */
@Serializable
data class NoteChangeRequest(val item: String, val reason: String? = null, val space: NoteSpace? = null)

/** What the moderation team changed about a story. */
@Serializable
data class NoteStoryChange(
    val fields: List<String> = emptyList(),
    val after: AfterChange? = null,
    @SerialName("reason_text") val reasonText: String? = null,
) {
    /** The new values the words depend on. */
    @Serializable
    data class AfterChange(val visibility: String? = null)
}

/** What the moderation team changed about an account. */
@Serializable
data class NoteProfileChange(val detail: String, val reason: String? = null)

/** A data request, by its reference. */
@Serializable
data class NoteDataRequest(val reference: String)

/** A page with entries, while it is up. */
@Serializable
data class NoteLandingPage(
    val slug: String,
    @SerialName("title_ro") val titleRo: String? = null,
    @SerialName("title_en") val titleEn: String? = null,
)

/** A live session, while it is listed. */
@Serializable
data class NoteLiveSession(
    @SerialName("title_ro") val titleRo: String? = null,
    @SerialName("title_en") val titleEn: String? = null,
    @SerialName("starts_at") val startsAt: String,
)

/** A forum thread, while the reader may open it. */
@Serializable
data class NoteForumThread(val number: Int, @SerialName("forum_slug") val forumSlug: String, val title: String)

/** The paragraph a comment is on, or null when it is on the whole chapter or on text since changed. */
val NoteAnswer.commentParagraph: Int? get() = commentPlace?.intOrNull
