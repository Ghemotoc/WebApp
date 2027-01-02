/*
 * What the Library's database functions answer (APPS-LIB-1): my_library(), my_reading_lists(),
 * reading_list(), my_follows() and my_reading_habit().
 * Who calls it: LibraryRepository reads these; the Library's pages draw them.
 * What it calls next: the story card's shape in ui/stories.
 *
 * Hand-written because the database types say only "JSON" for these answers. A field a page can do
 * without has a default, so a change in the database never empties a page.
 */
package tech.ghemotoc.ui.library

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import tech.ghemotoc.ui.stories.NUMBERED_CHAPTER
import tech.ghemotoc.ui.stories.StoryCardAnswer

/** How many stories are on each list that fills by itself. */
@Serializable
data class ListCountsAnswer(val reading: Int = 0, val saved: Int = 0, val finished: Int = 0)

/**
 * Where the reader is in a story, for a line under its title.
 *
 * @property kindNumber the chapter's number, or null for a named part such as a prologue.
 * @property hasNewChapter true when a chapter came out since the reader last read.
 */
@Serializable
data class CardPlaceAnswer(
    val kind: String = NUMBERED_CHAPTER,
    @SerialName("kind_number") val kindNumber: Int? = null,
    @SerialName("has_new_chapter") val hasNewChapter: Boolean = false,
)

/**
 * Where the reader stopped in a story.
 *
 * @property deviceKind "phone", "tablet" or "computer".
 */
@Serializable
data class RecentPlaceAnswer(
    @SerialName("chapter_code") val chapterCode: String,
    val kind: String = NUMBERED_CHAPTER,
    @SerialName("kind_number") val kindNumber: Int? = null,
    @SerialName("device_kind") val deviceKind: String? = null,
    @SerialName("saved_at") val savedAt: String? = null,
)

/** A story read lately. */
@Serializable
data class RecentStoryAnswer(val story: StoryCardAnswer, val place: RecentPlaceAnswer)

/** The answer of my_library(). [places] go by the story's slug. */
@Serializable
data class LibraryAnswer(
    val counts: ListCountsAnswer = ListCountsAnswer(),
    @SerialName("continue_reading") val readLately: List<RecentStoryAnswer> = emptyList(),
    val places: Map<String, CardPlaceAnswer> = emptyMap(),
)

/** One story on a shelf, by name; Edit shelf lists every one, however long the shelf. */
@Serializable
data class ShelfEntryAnswer(val slug: String, val title: String)

/**
 * One bookshelf (the database calls it a reading list).
 *
 * @property covers the latest 20 stories, newest first.
 * @property entries every story, newest first; only on the answer for one shelf.
 */
@Serializable
data class ShelfAnswer(
    val id: String,
    val name: String,
    @SerialName("is_public") val isPublic: Boolean = false,
    @SerialName("is_own") val isOwn: Boolean = false,
    @SerialName("story_count") val storyCount: Int = 0,
    val covers: List<StoryCardAnswer> = emptyList(),
    val entries: List<ShelfEntryAnswer> = emptyList(),
)

/** A followed writer. */
@Serializable
data class FollowedWriterAnswer(
    val handle: String,
    @SerialName("display_name") val displayName: String,
    @SerialName("last_published_at") val lastPublishedAt: String? = null,
)

/** The answer of my_follows(); [genres] are slugs and [tags] are names. */
@Serializable
data class FollowsAnswer(
    val writers: List<FollowedWriterAnswer> = emptyList(),
    val stories: List<StoryCardAnswer> = emptyList(),
    val genres: List<String> = emptyList(),
    val tags: List<String> = emptyList(),
) {
    /** Everything followed, for the number beside "Following". */
    val total: Int get() = writers.size + stories.size + genres.size + tags.size
}

/** Minutes read on one day, "2026-12-23". */
@Serializable
data class ReadingDayAnswer(val day: String, val minutes: Int = 0)

/**
 * The answer of my_reading_habit(); the function answers null while reading days are off.
 *
 * @property isUnder18 true also while the age isn't known: no reminder in quiet hours then.
 */
@Serializable
data class ReadingHabitAnswer(
    val target: Int? = null,
    val remindersOn: Boolean = false,
    val reminderTime: String? = null,
    val minutesToday: Int = 0,
    val lastSevenDays: List<ReadingDayAnswer> = emptyList(),
    val isUnder18: Boolean = true,
)

/** A reading goal. @property categorySlug the one story form it counts, or null for any story. */
@Serializable
data class ReadingGoalChoice(
    @SerialName("stories_per_month") val storiesPerMonth: Int,
    @SerialName("category_slug") val categorySlug: String? = null,
)

/**
 * The answer of my_reading_goal().
 *
 * @property isShown false while the team has switched the reading goal off.
 * @property goal null before the member sets one: it is a choice.
 * @property finishedThisMonth the stories on Finished since the first of the month that count.
 */
@Serializable
data class ReadingGoalAnswer(
    @SerialName("is_shown") val isShown: Boolean = false,
    val goal: ReadingGoalChoice? = null,
    @SerialName("finished_this_month") val finishedThisMonth: Int = 0,
) {
    /** How much of the goal is reached, from 0 to 1. */
    val part: Float get() = goal?.let { (finishedThisMonth / it.storiesPerMonth.toFloat()).coerceIn(0f, 1f) } ?: 0f
}

/** The outcome of a change to a shelf: "ok", or "not_found" when the shelf is gone. */
@Serializable
data class ShelfOutcomeAnswer(val outcome: String? = null)
