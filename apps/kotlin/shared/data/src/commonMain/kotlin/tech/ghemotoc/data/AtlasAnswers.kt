/*
 * What the database answers about a Story Atlas: characters, the story world, the storyline and
 * the notes (S1-E16-28; src/features/atlas/api/ on the website).
 * Who calls it: AtlasRepository, StoryWorldRepository and the Atlas screens.
 * What it calls next: nothing.
 *
 * Kinds, roles and presets stay text: the database may learn new ones before an app does, and a
 * screen then leaves out the word it doesn't know instead of failing.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import tech.ghemotoc.core.api.PictureStateAnswer

/**
 * One character.
 *
 * @property sheet what the writer filled in, by the field's name in the database.
 * @property ownValues what stands in the writer's own details, by the detail's ID.
 * @property picture their drawing and where its check stands, or null without one.
 * @property showsFrom the chapter readers get to first, in the writer's preview only; the same in the
 *   relationships and entries below.
 */
@Serializable
data class AtlasCharacter(
    val id: String,
    val name: String,
    val role: String = "",
    val gender: String? = null,
    val sheet: Map<String, String?> = emptyMap(),
    @SerialName("first_appearance") val firstAppearance: String? = null,
    @SerialName("updated_at") val updatedAt: String? = null,
    @SerialName("custom_values") val ownValues: Map<String, String?> = emptyMap(),
    val picture: PictureStateAnswer? = null,
    @SerialName("picture_alt") val pictureAlt: String = "",
    @SerialName("show_from") val showsFrom: ShowsFrom? = null,
) {
    /** What stands in [field], or null when it is empty. */
    fun detail(field: String): String? = sheet[field]?.trim()?.takeIf { it.isNotEmpty() }

    /** The line under the name. */
    val summary: String? get() = detail(SUMMARY)

    companion object {
        const val SUMMARY = "summary"
    }
}

/** How two characters are connected, read from [from] to [to]. @property note only the writer gets it. */
@Serializable
data class AtlasRelationship(
    val id: String = "",
    val from: String,
    val to: String,
    val kind: String,
    @SerialName("custom_label") val customLabel: String = "",
    @SerialName("reverse_label") val reverseLabel: String = "",
    @SerialName("cousin_degree") val cousinDegree: Int? = null,
    @SerialName("cousin_removed") val cousinRemoved: Int? = null,
    val note: String = "",
    @SerialName("show_from") val showsFrom: ShowsFrom? = null,
)

/** A chapter as the Atlas names it. @property kind "chapter", or a named part such as "prologue". */
@Serializable
data class AtlasChapter(
    val code: String,
    val title: String = "",
    val position: Int = 0,
    val kind: String = NUMBERED,
    val status: String = "",
    @SerialName("act_id") val actId: String? = null,
    @SerialName("world_date") val worldDate: String = "",
    @SerialName("world_sort") val worldSort: Double? = null,
) {
    companion object {
        /** The kind that has a number. */
        const val NUMBERED = "chapter"
    }
}

/** The story an answer is about. */
@Serializable
data class AtlasStory(val id: String = "", val slug: String = "", val title: String = "")

/**
 * A detail the writer added to every character's sheet in a story (S1-E16-41; S1-E17-10 on the website).
 *
 * @property isHidden removed from the sheets; what was written in it is kept.
 * @property sheetGroup the ready-made group it stands in, or null.
 * @property ownGroup the writer's own group it stands in, or null. With neither it has no group.
 */
@Serializable
data class OwnDetail(
    val id: String,
    val name: String,
    @SerialName("is_hidden") val isHidden: Boolean = false,
    @SerialName("sheet_group") val sheetGroup: String? = null,
    @SerialName("own_group") val ownGroup: String? = null,
)

/**
 * Every character of a story and how they are connected.
 *
 * @property details the writer's own, in their order.
 * @property categoryColors the colors the writer picked, by the category of the relationship; one they
 *   never changed isn't here (swatchOf() in AtlasRules knows its color).
 */
@Serializable
data class AtlasCast(
    val story: AtlasStory = AtlasStory(),
    val characters: List<AtlasCharacter> = emptyList(),
    val relationships: List<AtlasRelationship> = emptyList(),
    val chapters: List<AtlasChapter> = emptyList(),
    @SerialName("fields") val details: List<OwnDetail> = emptyList(),
    @SerialName("relationship_colours") val categoryColors: Map<String, String> = emptyMap(),
)

/** A part of the story world. @property preset which ready-made one, or null; @property name the writer's own name for it. */
@Serializable
data class WorldSection(val id: String, val preset: String? = null, val name: String? = null, val position: Int = 0)

/** One entry of the story world. */
@Serializable
data class WorldEntry(
    val id: String,
    @SerialName("section_id") val sectionId: String = "",
    val title: String,
    val tags: List<String> = emptyList(),
    val body: String = "",
    @SerialName("updated_at") val updatedAt: String? = null,
    @SerialName("show_from") val showsFrom: ShowsFrom? = null,
)

/** The story world. */
@Serializable
data class AtlasWorld(
    val story: AtlasStory = AtlasStory(),
    val sections: List<WorldSection> = emptyList(),
    val entries: List<WorldEntry> = emptyList(),
)

/** One act. */
@Serializable
data class StoryAct(val id: String = "", val name: String, val position: Int = 0)

/** Something that happens in the story. @property sortValue places it on the timeline; readers never see it. */
@Serializable
data class StoryEvent(
    val id: String,
    val title: String,
    @SerialName("display_date") val displayDate: String = "",
    @SerialName("sort_value") val sortValue: Double = 0.0,
    val description: String = "",
)

/** The order of the story: its acts, chapters and events. */
@Serializable
data class Storyline(
    val title: String = "",
    val chapters: List<AtlasChapter> = emptyList(),
    val acts: List<StoryAct> = emptyList(),
    val events: List<StoryEvent> = emptyList(),
)

/**
 * A question, an idea, a to-do or a decision.
 *
 * @property outcome what the writer decided or did, or "".
 * @property doneAt when it was ticked off, or null.
 */
@Serializable
data class StoryNote(
    val id: String,
    val kind: String,
    val body: String,
    val outcome: String = "",
    @SerialName("done_at") val doneAt: String? = null,
)

/** The notes. */
@Serializable
data class StoryNotes(val title: String = "", val items: List<StoryNote> = emptyList())

/** How much each part holds. @property areas the parts this story uses; @property readers how many readers see. */
@Serializable
data class AtlasCounts(
    @SerialName("category_slug") val categorySlug: String? = null,
    val areas: List<String> = emptyList(),
    val characters: Int = 0,
    val world: Int = 0,
    val storyline: Int = 0,
    val ideas: Int = 0,
    val readers: Int = 0,
)

/**
 * One place that names an entry or a character.
 *
 * @property ref the item's ID, or the chapter's code.
 * @property number a chapter's place in the book, when the database says it.
 * @property chapter the code of the chapter a scene is in, or null.
 */
@Serializable
data class Mention(val kind: String, val ref: String, val title: String = "", val number: Int? = null, val chapter: String? = null)

/** A chapter a character is in. @property isPointOfView true when they tell it; @property isPresent when its plan has them there. */
@Serializable
data class ChapterAppearance(
    val code: String,
    val position: Int = 0,
    val title: String = "",
    @SerialName("is_pov") val isPointOfView: Boolean = false,
    @SerialName("is_present") val isPresent: Boolean = false,
)
