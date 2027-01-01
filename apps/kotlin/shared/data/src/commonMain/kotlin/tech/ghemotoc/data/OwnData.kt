/*
 * The member's data file as the app reads it: their stories, chapters, plans and shelves
 * (S1-E16-41; the website's src/features/data-export/api/dataExport.ts).
 * Who calls it: OwnDataRepository, and ui/ownfiles, which turns it into Word, PDF and Markdown.
 * What it calls next: nothing.
 *
 * The rows hold only what a file prints. data.json in the copy of the whole account keeps the
 * database's answer as it came, so nothing is lost there.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import tech.ghemotoc.core.api.PictureStateAnswer

/** What the member is called in a file. */
@Serializable
data class OwnName(val handle: String = "", @SerialName("pen_name") val penName: String? = null) {
    /** The pen name, or the username without one. */
    val shown: String get() = penName ?: handle
}

@Serializable
data class OwnAccount(val profile: OwnName? = null)

/** One story on a shelf. @property path its address on the website, or null when it can't be read any more. */
@Serializable
data class ShelfEntry(
    val shelf: String,
    val title: String = "",
    val writer: String = "",
    val path: String? = null,
    @SerialName("added_at") val addedAt: String = "",
)

/** One of the member's stories. @property playCast a play's characters, as the database keeps them. */
@Serializable
data class OwnStoryRow(
    val id: String,
    val slug: String,
    val title: String,
    @SerialName("language_code") val languageCode: String,
    @SerialName("completion_status") val status: String = "",
    @SerialName("created_at") val createdAt: String,
    @SerialName("first_published_at") val firstPublishedAt: String? = null,
    @SerialName("updated_at") val updatedAt: String,
    @SerialName("deleted_at") val deletedAt: String? = null,
    @SerialName("play_cast") val playCast: JsonElement? = null,
)

/** A chapter. The download of an Atlas sends only its name and place, so the rest can be empty. */
@Serializable
data class OwnChapterRow(
    val id: String,
    @SerialName("story_id") val storyId: String,
    val position: Int,
    val status: String = "",
    val layout: String = "",
    @SerialName("poem_alignment") val poemAlignment: String = "",
    @SerialName("draft_title") val draftTitle: String = "",
    @SerialName("published_title") val publishedTitle: String? = null,
    @SerialName("draft_body") val draftBody: String = "",
    @SerialName("created_at") val createdAt: String = "",
    @SerialName("first_published_at") val firstPublishedAt: String? = null,
    @SerialName("last_published_at") val lastPublishedAt: String? = null,
    @SerialName("deleted_at") val deletedAt: String? = null,
)

/** A music or video card in a chapter. */
@Serializable
data class OwnCardRow(val id: String, @SerialName("source_url") val address: String, val title: String? = null)

/** A picture the member uploaded, and its file. */
@Serializable
data class OwnPictureRow(val id: String, val bucket: String, val path: String)

/** "At a glance" of a plan. */
@Serializable
data class PlanGlanceRow(
    @SerialName("story_id") val storyId: String,
    val logline: String = "",
    @SerialName("series_name") val seriesName: String = "",
    @SerialName("word_target") val wordTarget: Int? = null,
    @SerialName("writing_status") val writingStatus: String = "",
    @SerialName("publishing_route") val publishingRoute: String = "",
    @SerialName("linked_project_label") val linkLabel: String = "",
    @SerialName("linked_project_url") val linkAddress: String = "",
)

@Serializable
data class PlanActRow(val id: String, @SerialName("story_id") val storyId: String, val position: Int, val name: String)

/** A character. @property isPrivate marked "Only me", like the other rows with this property. */
@Serializable
data class PlanCharacterRow(
    val id: String,
    @SerialName("story_id") val storyId: String,
    val name: String,
    val role: String = "",
    val gender: String? = null,
    val sheet: Map<String, String?> = emptyMap(),
    @SerialName("custom_values") val ownValues: Map<String, String?> = emptyMap(),
    @SerialName("first_appearance_chapter_id") val firstChapterId: String? = null,
    @SerialName("is_private") val isPrivate: Boolean = false,
)

/** A detail the writer added to every sheet. */
@Serializable
data class PlanDetailRow(val id: String, @SerialName("story_id") val storyId: String, val name: String, val position: Int = 0)

@Serializable
data class PlanRelationshipRow(
    val id: String,
    @SerialName("story_id") val storyId: String,
    @SerialName("from_character_id") val from: String,
    @SerialName("to_character_id") val to: String,
    val kind: String,
    @SerialName("custom_label") val customLabel: String = "",
    @SerialName("reverse_label") val reverseLabel: String = "",
    @SerialName("cousin_degree") val cousinDegree: Int? = null,
    @SerialName("cousin_removed") val cousinRemoved: Int? = null,
    val note: String = "",
    @SerialName("is_private") val isPrivate: Boolean = false,
)

@Serializable
data class PlanSectionRow(
    val id: String,
    @SerialName("story_id") val storyId: String,
    val preset: String? = null,
    val name: String = "",
    val position: Int = 0,
    @SerialName("is_private") val isPrivate: Boolean = false,
)

@Serializable
data class PlanEntryRow(
    val id: String,
    @SerialName("story_id") val storyId: String,
    @SerialName("section_id") val sectionId: String,
    val title: String,
    val tags: List<String> = emptyList(),
    val body: String = "",
    @SerialName("is_private") val isPrivate: Boolean = false,
)

@Serializable
data class PlanEventRow(
    val id: String,
    @SerialName("story_id") val storyId: String,
    val title: String,
    @SerialName("display_date") val shownDate: String = "",
    @SerialName("sort_value") val sortValue: Double = 0.0,
    val description: String = "",
    @SerialName("is_private") val isPrivate: Boolean = false,
)

/** The plan beside a chapter. */
@Serializable
data class ChapterPlanRow(
    @SerialName("chapter_id") val chapterId: String,
    @SerialName("story_id") val storyId: String,
    val kind: String = "",
    @SerialName("planning_status") val status: String = "",
    @SerialName("pov_character_id") val tellerId: String? = null,
    @SerialName("pov_is_narrator") val isToldByNarrator: Boolean = false,
    @SerialName("act_id") val actId: String? = null,
    @SerialName("word_target") val wordTarget: Int? = null,
    @SerialName("world_date") val worldDate: String = "",
    val location: String = "",
    val summary: String = "",
)

/** Someone who is in a chapter. */
@Serializable
data class ChapterPersonRow(
    @SerialName("chapter_id") val chapterId: String,
    @SerialName("character_id") val characterId: String,
    @SerialName("story_id") val storyId: String,
)

@Serializable
data class ChapterSceneRow(
    @SerialName("chapter_id") val chapterId: String,
    @SerialName("story_id") val storyId: String,
    val position: Int,
    val title: String = "",
    val status: String = "",
    val summary: String = "",
)

@Serializable
data class PlanNoteRow(
    val id: String,
    @SerialName("story_id") val storyId: String,
    val kind: String = "",
    val body: String = "",
    val outcome: String = "",
    @SerialName("done_at") val doneAt: String? = null,
    @SerialName("created_at") val createdAt: String = "",
)

@Serializable
data class PlanMarketingRow(
    @SerialName("story_id") val storyId: String,
    @SerialName("back_cover_blurb") val backCoverBlurb: String = "",
    @SerialName("comparable_titles") val comparableTitles: String = "",
    @SerialName("hooks_keywords") val hooksKeywords: String = "",
    @SerialName("query_pitch") val queryPitch: String = "",
    @SerialName("launch_notes") val launchNotes: String = "",
)

/** The rows of a data file that become documents, by table. */
@Serializable
data class OwnTables(
    val stories: List<OwnStoryRow> = emptyList(),
    val chapters: List<OwnChapterRow> = emptyList(),
    @SerialName("chapter_embeds") val cards: List<OwnCardRow> = emptyList(),
    @SerialName("picture_checks") val pictures: List<OwnPictureRow> = emptyList(),
    @SerialName("story_plans") val glances: List<PlanGlanceRow> = emptyList(),
    @SerialName("story_plan_acts") val acts: List<PlanActRow> = emptyList(),
    @SerialName("story_characters") val characters: List<PlanCharacterRow> = emptyList(),
    @SerialName("story_character_fields") val details: List<PlanDetailRow> = emptyList(),
    @SerialName("story_character_relationships") val relationships: List<PlanRelationshipRow> = emptyList(),
    @SerialName("story_bible_sections") val sections: List<PlanSectionRow> = emptyList(),
    @SerialName("story_bible_entries") val entries: List<PlanEntryRow> = emptyList(),
    @SerialName("story_events") val events: List<PlanEventRow> = emptyList(),
    @SerialName("chapter_plans") val chapterPlans: List<ChapterPlanRow> = emptyList(),
    @SerialName("chapter_plan_characters") val people: List<ChapterPersonRow> = emptyList(),
    @SerialName("chapter_scenes") val scenes: List<ChapterSceneRow> = emptyList(),
    @SerialName("story_ideas") val notes: List<PlanNoteRow> = emptyList(),
    @SerialName("story_marketing") val marketing: List<PlanMarketingRow> = emptyList(),
)

/** The parts of the data file the app reads. */
@Serializable
data class OwnRecords(
    @SerialName("user_id") val userId: String,
    @SerialName("made_at") val madeAt: String = "",
    val account: OwnAccount = OwnAccount(),
    val library: List<ShelfEntry> = emptyList(),
    val tables: OwnTables = OwnTables(),
) {
    /** The byline of every file. */
    val writerName: String get() = account.profile?.shown.orEmpty()
}

/** The data file. @property whole the database's answer as it came, for data.json. */
class OwnData(val whole: JsonObject, val records: OwnRecords)

/** One book of an Atlas to download. @property pictures the characters' pictures, by the character's ID. */
@Serializable
data class AtlasBook(
    val id: String,
    val slug: String,
    val title: String,
    @SerialName("language_code") val languageCode: String,
    val tables: OwnTables,
    val pictures: Map<String, PictureStateAnswer> = emptyMap(),
)

/** What an Atlas file is made from. @property seriesName the series, when every book of it is here. */
class AtlasBooks(val seriesName: String?, val books: List<AtlasBook>)
