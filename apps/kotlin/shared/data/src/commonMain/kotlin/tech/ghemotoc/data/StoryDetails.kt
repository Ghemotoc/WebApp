/*
 * What the writer set about one of their stories, as Story settings shows it (S1-E16-35).
 * Who calls it: OwnStoryRepository reads it; the Story settings screens show it.
 * What it calls next: nothing. It is the member's own row of stories (row-level security gives
 * nobody else's).
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import tech.ghemotoc.core.database.AiDisclosure
import tech.ghemotoc.core.database.CoverKind
import tech.ghemotoc.core.database.CoverStyle
import tech.ghemotoc.core.database.CoverTitleFont
import tech.ghemotoc.core.database.StoryRating
import tech.ghemotoc.core.database.StoryRatingReason
import tech.ghemotoc.core.database.StoryVisibility

/** The columns Story settings asks for. */
internal const val DETAIL_COLUMNS =
    "id,slug,title,blurb,language_code,cover_kind,cover_design,cover_background,cover_accent,cover_style," +
        "cover_title_font,completion_status,visibility,is_app_only,hidden_in_countries,set_in_countries," +
        "comments_enabled,comment_audience,comments_paused_until,deleted_at,rating,is_fan_fiction,is_parody," +
        "deals_with_abuse_or_coercion,content_note,ai_disclosure,rating_reasons,categories(slug)," +
        "story_tags(tags(name,tag_names(language_code,name))),genre_slugs,mood_slugs"

/** The longest title and blurb the database takes. */
const val LONGEST_STORY_TITLE: Int = 200
const val LONGEST_BLURB: Int = 500

/** The most countries a story is set in, and the most it is hidden in. */
const val MOST_SET_IN: Int = 5
const val MOST_HIDDEN_IN: Int = 60

/** Who can add a comment. */
enum class CommentRule { Everyone, Followers, Nobody }

/** How long new comments pause, in the database's word. */
enum class CommentPause(internal val word: String) { Off("off"), Day("24h"), ThreeDays("3d"), Week("7d") }

/**
 * How a story's cover looks.
 *
 * @property kind drawn by the app from the story, drawn from a pattern the writer picked, or a picture.
 */
data class StoryCoverLook(
    val kind: CoverKind = CoverKind.AUTOMATIC,
    val design: String? = null,
    val background: String? = null,
    val accent: String? = null,
    val style: CoverStyle = CoverStyle.LABEL,
    val titleFont: CoverTitleFont = CoverTitleFont.READING,
)

/**
 * One of the member's stories.
 *
 * @property storyId picks the automatic cover and the folder of an uploaded one; never shown.
 * @property setIn countries the story takes place in, as two capital letters.
 * @property hiddenIn countries where nobody finds it.
 * @property pausedUntil when new comments open again (ISO 8601), or null; it can lie in the past.
 */
data class StoryDetails(
    val storyId: String,
    val slug: String,
    val title: String,
    val blurb: String,
    val languageCode: String,
    val categorySlug: String,
    val tags: List<KnownTag>,
    val setIn: List<String>,
    val cover: StoryCoverLook,
    val isCompleted: Boolean,
    val visibility: StoryVisibility,
    val isAppOnly: Boolean,
    val hiddenIn: List<String>,
    val comments: CommentRule,
    val pausedUntil: String?,
    val labels: StoryLabels,
    val genres: List<String> = emptyList(),
    val moods: List<String> = emptyList(),
)

@Serializable
internal data class DetailCategoryRow(val slug: String)

@Serializable
internal data class StoryTagRow(val tags: KnownTag? = null)

/** A story's row for Story settings. */
@Serializable
internal data class DetailRow(
    private val id: String,
    private val slug: String,
    private val title: String,
    private val blurb: String = "",
    @SerialName("language_code") private val languageCode: String = "",
    @SerialName("cover_kind") private val coverKind: CoverKind = CoverKind.AUTOMATIC,
    @SerialName("cover_design") private val coverDesign: String? = null,
    @SerialName("cover_background") private val coverBackground: String? = null,
    @SerialName("cover_accent") private val coverAccent: String? = null,
    @SerialName("cover_style") private val coverStyle: CoverStyle? = null,
    @SerialName("cover_title_font") private val coverTitleFont: CoverTitleFont? = null,
    @SerialName("completion_status") private val completionStatus: String? = null,
    private val visibility: StoryVisibility = StoryVisibility.PUBLIC,
    @SerialName("is_app_only") private val isAppOnly: Boolean = false,
    @SerialName("hidden_in_countries") private val hiddenIn: List<String>? = null,
    @SerialName("set_in_countries") private val setIn: List<String>? = null,
    @SerialName("genre_slugs") private val genreSlugs: List<String>? = null,
    @SerialName("mood_slugs") private val moodSlugs: List<String>? = null,
    @SerialName("comments_enabled") private val commentsEnabled: Boolean = true,
    @SerialName("comment_audience") private val commentAudience: String = "everyone",
    @SerialName("comments_paused_until") private val pausedUntil: String? = null,
    @SerialName("deleted_at") val deletedAt: String? = null,
    private val rating: StoryRating? = null,
    @SerialName("is_fan_fiction") private val isFanFiction: Boolean = false,
    @SerialName("is_parody") private val isParody: Boolean = false,
    @SerialName("deals_with_abuse_or_coercion") private val hasAbuse: Boolean = false,
    @SerialName("content_note") private val contentNote: String? = null,
    @SerialName("ai_disclosure") private val ai: AiDisclosure? = null,
    @SerialName("rating_reasons") private val ratingReasons: List<StoryRatingReason>? = null,
    private val categories: DetailCategoryRow? = null,
    @SerialName("story_tags") private val storyTags: List<StoryTagRow> = emptyList(),
) {
    fun toDetails() = StoryDetails(
        storyId = id,
        slug = slug,
        title = title,
        blurb = blurb,
        languageCode = languageCode,
        categorySlug = categories?.slug.orEmpty(),
        tags = storyTags.mapNotNull { it.tags },
        setIn = setIn.orEmpty(),
        cover = coverLook(),
        isCompleted = completionStatus == "completed",
        visibility = visibility,
        isAppOnly = isAppOnly,
        hiddenIn = hiddenIn.orEmpty(),
        comments = commentRule(),
        pausedUntil = pausedUntil,
        labels = labels(),
        genres = genreSlugs.orEmpty(),
        moods = moodSlugs.orEmpty(),
    )

    /** An upload without a style is the picture alone, as on the website. */
    private fun coverLook() = StoryCoverLook(
        kind = coverKind,
        design = coverDesign,
        background = coverBackground,
        accent = coverAccent,
        style = coverStyle ?: if (coverKind == CoverKind.UPLOAD) CoverStyle.CUSTOM else CoverStyle.LABEL,
        titleFont = coverTitleFont ?: CoverTitleFont.READING,
    )

    private fun commentRule(): CommentRule = when {
        !commentsEnabled -> CommentRule.Nobody
        commentAudience == "followers" -> CommentRule.Followers
        else -> CommentRule.Everyone
    }

    private fun labels() = StoryLabels(
        rating = rating,
        reasons = ratingReasons.orEmpty().toSet(),
        isFanFiction = isFanFiction,
        isParody = isParody,
        hasAbuse = hasAbuse,
        contentNote = contentNote.orEmpty(),
        ai = ai,
    )
}
