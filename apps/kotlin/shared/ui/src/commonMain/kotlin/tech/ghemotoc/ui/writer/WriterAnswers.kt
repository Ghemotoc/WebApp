/*
 * A writer's profile and public bookshelves as the database answers them (APPS-HUB-6): the JSON of
 * get_writer_profile(), profile_activity(), writer_follow_state() and profile_bookshelves().
 * Who calls it: WriterRepository.
 * What it calls next: nothing.
 *
 * Hand-written because the database types say only "JSON" for these answers. The database never
 * sends a user ID, an age or an email address here (CLAUDE.md rule 15).
 */
package tech.ghemotoc.ui.writer

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import tech.ghemotoc.ui.covers.coverWriterName
import tech.ghemotoc.ui.stories.StoryCardAnswer

/** The category whose parts are called poems. */
private const val POETRY = "poetry"

/**
 * A profile.
 *
 * @property displayName the pen name, or the username without one.
 * @property isLimited the writer shares the rest of the profile with fewer people.
 * @property iBlocked the reader blocks this person, so there are no stories to show.
 * @property canMessage the reader can start a chat; the database decides and never says why not.
 * @property stories every story this reader may see, the one with the newest chapter first.
 */
@Serializable
data class WriterProfileAnswer(
    val handle: String,
    @SerialName("display_name") val displayName: String,
    val bio: String = "",
    val headline: String = "",
    @SerialName("website_url") val websiteUrl: String? = null,
    @SerialName("is_limited") val isLimited: Boolean = false,
    @SerialName("is_me") val isMe: Boolean = false,
    @SerialName("i_blocked") val iBlocked: Boolean = false,
    @SerialName("can_message") val canMessage: Boolean? = null,
    val stories: List<WriterStoryAnswer> = emptyList(),
)

/** One of the writer's stories. */
@Serializable
data class WriterStoryAnswer(
    val slug: String,
    val title: String,
    @SerialName("category_slug") val categorySlug: String? = null,
    @SerialName("completion_status") val completionStatus: String? = null,
    val rating: String? = null,
    @SerialName("chapter_count") val chapterCount: Int = 0,
) {
    /** True when the story's numbered parts are poems. */
    val isPoetry: Boolean get() = categorySlug == POETRY
}

/** How the writer's circle looks. @property initialsColour one of the website's seven colour names. */
@Serializable
data class WriterLookAnswer(@SerialName("initials_colour") val initialsColour: String? = null)

/** How many follow the writer, and whether the reader does. */
@Serializable
data class WriterFollowAnswer(
    val following: Boolean = false,
    @SerialName("follower_count") val followerCount: Int = 0,
)

/** The part of profile_activity() the page uses. */
@Serializable
data class WriterActivityAnswer(@SerialName("public_bookshelves") val publicBookshelves: Int = 0)

/** Whose bookshelf it is. */
@Serializable
data class ShelfOwnerAnswer(val handle: String, @SerialName("pen_name") val penName: String? = null) {
    /** The pen name, or "@handle". */
    val shownName: String get() = coverWriterName(handle, penName?.takeIf { it.isNotBlank() } ?: handle)
}

/** One public bookshelf. @property covers its latest 20 stories. */
@Serializable
data class PublicShelfAnswer(
    val id: String,
    val name: String,
    val owner: ShelfOwnerAnswer? = null,
    @SerialName("story_count") val storyCount: Int = 0,
    val covers: List<StoryCardAnswer> = emptyList(),
)
