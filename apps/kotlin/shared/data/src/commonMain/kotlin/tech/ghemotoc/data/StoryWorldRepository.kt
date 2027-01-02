/*
 * What a writer shares of a story's Atlas with readers (S1-E16-28;
 * src/features/atlas/api/publicPlan.ts on the website).
 * Who calls it: the Story world pages and the story page, through GhemotocBackend.storyWorld.
 * What it calls next: get_public_story_plan(). The database leaves out what is private and what
 * belongs to a chapter this reader hasn't reached, so nothing the app gets has to be hidden here.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import tech.ghemotoc.core.database.GetPublicStoryPlanRpc

/** The parts a writer can open, as the database names them. */
object SharedPart {
    const val CHARACTERS = "characters"
    const val MAP = "relationship_map"
    const val FAMILY = "family_tree"
    const val WORLD = "bible"
    const val TIMELINE = "timeline"
}

/** One section of the world with the entries readers see. */
@Serializable
data class SharedSection(
    val id: String,
    val preset: String? = null,
    val name: String? = null,
    val entries: List<WorldEntry> = emptyList(),
)

/** A chapter readers can open. */
@Serializable
data class SharedChapter(val code: String, val title: String = "")

/** The chapter an item waits for. Only the writer's own preview names it (S1-E17-35). */
@Serializable
data class ShowsFrom(val position: Int, val title: String = "")

/**
 * What readers see.
 *
 * @property areas the parts the writer opened.
 * @property isPublished false only in the preview of a story that isn't out yet.
 */
@Serializable
data class SharedWorld(
    val story: AtlasStory = AtlasStory(),
    val areas: List<String> = emptyList(),
    val characters: List<AtlasCharacter> = emptyList(),
    val relationships: List<AtlasRelationship> = emptyList(),
    val sections: List<SharedSection> = emptyList(),
    val events: List<SharedEvent> = emptyList(),
    val chapters: List<SharedChapter> = emptyList(),
    @SerialName("is_published") val isPublished: Boolean = true,
) {
    /** Every entry, section after section. */
    val entries: List<WorldEntry> get() = sections.flatMap { it.entries }

    /** The number of the chapter with this [code] among those readers can open, or null. */
    fun chapterNumber(code: String?): Int? = chapters.indexOfFirst { it.code == code }.takeIf { it >= 0 }?.plus(1)
}

/** An event readers see; without the value that places it. */
@Serializable
data class SharedEvent(
    val id: String,
    val title: String,
    @SerialName("display_date") val displayDate: String = "",
    val description: String = "",
    @SerialName("show_from") val showsFrom: ShowsFrom? = null,
)

/** Reads the shared part of an Atlas. */
class StoryWorldRepository(private val calls: DatabaseCalls) {
    /** What readers see of the story's Atlas; NotFound when the writer shares nothing. */
    suspend fun shared(storySlug: String): DataResult<SharedWorld> =
        calls.ask(
            GetPublicStoryPlanRpc.NAME,
            GetPublicStoryPlanRpc.Args(storySlug),
            GetPublicStoryPlanRpc.Args.serializer(),
            SharedWorld.serializer(),
        )
}
