/*
 * The plan beside a chapter: what happens in it, who is there, and its scenes (S1-E16-41;
 * src/features/atlas/api/chapterPlans.ts on the website).
 * Who calls it: ChapterPlanModel, through GhemotocBackend.chapterPlans.
 * What it calls next: the chapter plan functions of the database, which answer only for the
 * member's own chapters. Readers never see a plan.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.core.database.AddChapterSceneRpc
import tech.ghemotoc.core.database.ChapterPlanRpc
import tech.ghemotoc.core.database.DeleteChapterSceneRpc
import tech.ghemotoc.core.database.MoveChapterSceneRpc
import tech.ghemotoc.core.database.SetChapterCharacterPresentRpc
import tech.ghemotoc.core.database.UpdateChapterPlanRpc
import tech.ghemotoc.core.database.UpdateChapterSceneRpc

/** The fields of a plan. @property worldSort the number that puts the chapter on the timeline. */
@Serializable
data class ChapterPlanFields(
    val kind: String = AtlasChapter.NUMBERED,
    @SerialName("planning_status") val status: String = "idea",
    @SerialName("pov_character_id") val povCharacterId: String? = null,
    @SerialName("pov_is_narrator") val isToldByNarrator: Boolean = false,
    @SerialName("act_id") val actId: String? = null,
    @SerialName("word_target") val wordTarget: Int? = null,
    @SerialName("world_date") val worldDate: String = "",
    @SerialName("world_sort") val worldSort: Double? = null,
    val location: String = "",
    val summary: String = "",
) {
    /** Who tells the chapter. */
    val teller: Teller
        get() = when {
            isToldByNarrator -> Teller.Narrator
            povCharacterId != null -> Teller.Character(povCharacterId)
            else -> Teller.Unknown
        }
}

/** Whose point of view a chapter or a scene has. */
sealed interface Teller {
    /** The writer hasn't said. */
    data object Unknown : Teller

    /** Someone outside the story. Only a chapter can have it. */
    data object Narrator : Teller

    /** One of the story's characters. */
    data class Character(val id: String) : Teller
}

/** One scene, in the writer's order. */
@Serializable
data class ChapterScene(
    val id: String,
    val position: Int = 0,
    val title: String = "",
    @SerialName("pov_character_id") val povCharacterId: String? = null,
    val status: String = "idea",
    val summary: String = "",
)

/** A character of the story, as the plan's lists name them. */
@Serializable
data class PlanCharacter(val id: String, val name: String)

/**
 * The plan of one chapter with what its lists offer.
 *
 * @property presentIds the characters who are in the chapter.
 * @property characters every character of the story, by name.
 * @property acts every act of the story, in order.
 */
@Serializable
data class ChapterPlan(
    val plan: ChapterPlanFields = ChapterPlanFields(),
    @SerialName("present") val presentIds: List<String> = emptyList(),
    val scenes: List<ChapterScene> = emptyList(),
    val characters: List<PlanCharacter> = emptyList(),
    val acts: List<StoryAct> = emptyList(),
)

/** One change to a plan. Each names the fields the database knows; an empty text or null clears one. */
sealed class PlanChange(internal val fields: Map<String, JsonElement>) {
    /** "chapter", "prologue", "interlude" or "epilogue". */
    class Kind(kind: String) : PlanChange(mapOf("kind" to JsonPrimitive(kind)))

    /** How far the writer is, from "idea" to "done". */
    class Status(status: String) : PlanChange(mapOf("planning_status" to JsonPrimitive(status)))

    /** Who tells it: there is one teller at a time, so both fields go together. */
    class ToldBy(teller: Teller) : PlanChange(
        mapOf(
            "pov_character_id" to JsonPrimitive((teller as? Teller.Character)?.id.orEmpty()),
            "pov_is_narrator" to JsonPrimitive(teller == Teller.Narrator),
        ),
    )

    /** @param actId null for no act. */
    class Act(actId: String?) : PlanChange(mapOf("act_id" to JsonPrimitive(actId.orEmpty())))

    /** @param words null for no target. */
    class WordTarget(words: Int?) : PlanChange(mapOf("word_target" to (words?.let(::JsonPrimitive) ?: JsonNull)))

    /** The date in the story's own words. */
    class WorldDate(date: String) : PlanChange(mapOf("world_date" to JsonPrimitive(date)))

    /** @param number null takes the chapter off the timeline. */
    class WorldSort(number: Double?) : PlanChange(mapOf("world_sort" to (number?.let(::JsonPrimitive) ?: JsonNull)))

    /** Where it happens. */
    class Location(place: String) : PlanChange(mapOf("location" to JsonPrimitive(place)))

    /** What happens. */
    class Summary(text: String) : PlanChange(mapOf("summary" to JsonPrimitive(text)))
}

/** Reads and changes the plans of the member's own chapters. */
class ChapterPlanRepository(private val calls: DatabaseCalls) {
    /** The plan of one chapter; a chapter without one has an empty plan. */
    suspend fun plan(chapterCode: String): DataResult<ChapterPlan> =
        calls.ask(ChapterPlanRpc.NAME, ChapterPlanRpc.Args(chapterCode), ChapterPlanRpc.Args.serializer(), ChapterPlan.serializer())

    /** Saves one change; every other field stays as it is. */
    suspend fun change(chapterCode: String, change: PlanChange): DataResult<Unit> {
        val args = UpdateChapterPlanRpc.Args(JsonObject(change.fields), chapterCode)
        return calls.change(UpdateChapterPlanRpc.NAME, args, UpdateChapterPlanRpc.Args.serializer())
    }

    /** Says whether a character is in the chapter. */
    suspend fun setPresent(chapterCode: String, characterId: String, isPresent: Boolean): DataResult<Unit> {
        val args = SetChapterCharacterPresentRpc.Args(chapterCode, characterId, isPresent)
        return calls.change(SetChapterCharacterPresentRpc.NAME, args, SetChapterCharacterPresentRpc.Args.serializer())
    }

    /** Adds a scene after the last one; its ID. */
    suspend fun addScene(chapterCode: String, title: String): DataResult<String> =
        calls.make(AddChapterSceneRpc.NAME, AddChapterSceneRpc.Args(chapterCode, title), AddChapterSceneRpc.Args.serializer())

    /** Saves everything the writer can change about [scene]; its place has its own function. */
    suspend fun saveScene(scene: ChapterScene): DataResult<Unit> {
        val changes = mapOf(
            "title" to scene.title,
            "pov_character_id" to scene.povCharacterId.orEmpty(),
            "status" to scene.status,
            "summary" to scene.summary,
        )
        val args = UpdateChapterSceneRpc.Args(JsonObject(changes.mapValues { JsonPrimitive(it.value) }), scene.id)
        return calls.change(UpdateChapterSceneRpc.NAME, args, UpdateChapterSceneRpc.Args.serializer())
    }

    /** Moves a scene; the ones between make room. */
    suspend fun moveScene(sceneId: String, position: Int): DataResult<Unit> =
        calls.change(MoveChapterSceneRpc.NAME, MoveChapterSceneRpc.Args(position.toDouble(), sceneId), MoveChapterSceneRpc.Args.serializer())

    /** Deletes a scene. Nothing brings it back. */
    suspend fun deleteScene(sceneId: String): DataResult<Unit> =
        calls.change(DeleteChapterSceneRpc.NAME, DeleteChapterSceneRpc.Args(sceneId), DeleteChapterSceneRpc.Args.serializer())
}
