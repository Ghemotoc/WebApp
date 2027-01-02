/*
 * A story as the database lists it (APPS-HUB-1): the JSON of story_card_json(), which
 * browse_stories(), my_discover_cards() and my_library() all return.
 * Who calls it: HomeRepository, and later Search, Library and the writer pages.
 * What it calls next: the covers' rules, through [StoryCardAnswer.coverSource].
 *
 * Hand-written because the database types say only "JSON" for these answers. Every field a
 * screen can do without has a default, so a change in the database never empties a page.
 */
package tech.ghemotoc.ui.stories

import androidx.compose.runtime.Composable
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonObject
import tech.ghemotoc.ui.covers.CoverSource
import tech.ghemotoc.ui.covers.coverWriterName

/** The category whose numbered parts are called poems (the website's chapterUnitOf()). */
private const val POETRY = "poetry"

/** The cover kind the writer drew in the cover maker. */
private const val DRAWN = "drawn"

/** The cover kind the writer uploaded. */
private const val UPLOAD = "upload"

/**
 * The person who wrote the story.
 *
 * @property classicAuthor a classic's record of its author, or null for a member's story.
 */
@Serializable
data class StoryWriterAnswer(
    val handle: String,
    @SerialName("display_name") val displayName: String,
    @SerialName("classic_author") val classicAuthor: JsonObject? = null,
) {
    /**
     * The name as covers and lists show it: the pen name, "@handle" for a writer without one, or a
     * classic's author in the app's language.
     */
    val shownName: String
        @Composable get() =
            if (classicAuthor == null) coverWriterName(handle, displayName) else classicAuthorName(displayName)
}

/** What the writer chose for the cover. */
@Serializable
data class StoryCoverAnswer(
    val kind: String? = null,
    val design: String? = null,
    val background: String? = null,
    val accent: String? = null,
    val style: String? = null,
    @SerialName("title_font") val titleFont: String? = null,
)

/**
 * One story in a list.
 *
 * @property id picks the automatic cover; never shown.
 * @property slug the story's address, for AppRoute.Story.
 * @property completionStatus "ongoing" or "completed".
 * @property chapterCount every published part, prologues and epilogues included.
 * @property rating "all_ages", "13_plus", "16_plus" or "18_plus".
 * @property blurb the writer's short description; only some pages show it.
 */
@Serializable
data class StoryCardAnswer(
    val id: String,
    val slug: String,
    val title: String,
    val writer: StoryWriterAnswer,
    val cover: StoryCoverAnswer = StoryCoverAnswer(),
    @SerialName("category_slug") val categorySlug: String? = null,
    @SerialName("language_code") val languageCode: String? = null,
    val rating: String? = null,
    @SerialName("completion_status") val completionStatus: String? = null,
    @SerialName("chapter_count") val chapterCount: Int = 0,
    @SerialName("last_chapter_published_at") val lastChapterPublishedAt: String? = null,
    val blurb: String? = null,
) {
    /** True when the story's numbered parts are poems. */
    val isPoetry: Boolean get() = categorySlug == POETRY

    /** What the cover rules need. */
    val coverSource: CoverSource
        get() = CoverSource(
            storyId = id,
            isDrawn = cover.kind == DRAWN,
            design = cover.design,
            background = cover.background,
            accent = cover.accent,
            style = cover.style,
            titleFont = cover.titleFont,
            uploadedFor = slug.takeIf { cover.kind == UPLOAD },
        )
}

/** One page of browse_stories(). @property popularIn the country whose order Popular is in, or null for everyone's. */
@Serializable
data class StoryListAnswer(
    val total: Int = 0,
    val stories: List<StoryCardAnswer> = emptyList(),
    @SerialName("popular_in") val popularIn: String? = null,
)
