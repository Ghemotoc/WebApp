/*
 * A writer's Story Atlas that keeps what is changed, deleted and put back, as the database does (S1-E16-113, S1-E16-114).
 * Who calls it: ChangePlanWalk and ShapePlanWalk.
 * What it calls next: SampleDatabase, for the recorded answers of atlas-pages.json.
 */
package tech.ghemotoc.android.pictures

import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.TableReads

/** One list in an answer: which question holds it and under which name. */
private enum class PlanList(val question: String, val key: String) {
    Relationships("story_cast", "relationships"),
    Acts("story_storyline", "acts"),
    Events("story_storyline", "events"),
    Notes("story_ideas", "items"),
    Sections("story_bible", "sections"),
}

/** The writer of the Atlas pictures, whose changes stay. */
internal class PlanKeeper(private val sample: SampleDatabase = SampleDatabase("atlas-pages", live = null)) :
    DatabaseCalls,
    TableReads by sample {
    /** True while nothing can be saved. */
    @Volatile var refuses = false

    /** The colors picked, by category. */
    val colors = mutableMapOf<String, JsonElement>()

    private val changed = mutableMapOf<PlanList, List<JsonObject>>()

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        val change = args?.let { changeOf(name, it) }
        return when {
            change != null && refuses -> DataResult.Failure(DataProblem.Offline)
            change != null -> DataResult.Success(DataJson.decodeFromJsonElement(result, change()))
            else -> read(name, args, result)
        }
    }

    /** The rows of a list as they are now. */
    suspend fun relationships(): List<JsonObject> = rows(PlanList.Relationships)

    /** The events as they are now. */
    suspend fun events(): List<JsonObject> = rows(PlanList.Events)

    /** The sections of the story world as they are now, in their order. */
    suspend fun sections(): List<JsonObject> = rows(PlanList.Sections).sortedBy { it.word("position").toInt() }

    /** What a change does, or null when [name] only asks. */
    private fun changeOf(name: String, args: JsonObject): (suspend () -> JsonObject)? = when (name) {
        "change_character_relationship" -> ({ change(PlanList.Relationships, args.word("relationship_id"), relationshipOf(args)) })
        "delete_character_relationship" -> ({ delete(PlanList.Relationships, args.word("relationship_id"), "relationship") })
        "restore_character_relationship" -> ({ putBack(PlanList.Relationships, args) })
        "set_relationship_colour" -> ({ done { colors[args.word("category")] = args.getValue("colour") } })
        "rename_plan_act" -> ({ change(PlanList.Acts, args.word("act_id"), mapOf("name" to args.getValue("act_name"))) })
        "delete_plan_act" -> ({ delete(PlanList.Acts, args.word("act_id"), "act") })
        "update_story_event" -> ({ change(PlanList.Events, args.word("event_id"), args.getValue("changes").jsonObject) })
        "delete_story_event" -> ({ delete(PlanList.Events, args.word("event_id"), "event") })
        "restore_story_event" -> ({ putBack(PlanList.Events, args) })
        "update_story_idea" -> ({ change(PlanList.Notes, args.word("idea_id"), args.getValue("changes").jsonObject) })
        "delete_story_idea" -> ({ delete(PlanList.Notes, args.word("idea_id"), "idea") })
        "restore_story_idea" -> ({ putBack(PlanList.Notes, args) })
        "add_bible_section" -> ({ done { inOrder(sections() + newSection(args.word("section_name"))) } })
        "rename_bible_section" -> ({ change(PlanList.Sections, args.word("section_id"), mapOf("name" to args.getValue("section_name"))) })
        "move_bible_section" -> ({ done { inOrder(moved(args.word("section_id"), args.word("new_position").toInt())) } })
        "delete_bible_section" -> ({ delete(PlanList.Sections, args.word("section_id"), "section").also { inOrder(sections()) } })
        else -> null
    }

    private fun newSection(name: String) =
        JsonObject(mapOf("id" to JsonPrimitive("new"), "preset" to JsonNull, "name" to JsonPrimitive(name), "position" to JsonPrimitive(0)))

    private suspend fun moved(id: String, position: Int): List<JsonObject> {
        val section = sections().single { it.word("id") == id }
        return (sections() - section).toMutableList().apply { add(position - 1, section) }
    }

    /** Numbers the sections again from 1, as the database does after each change. */
    private fun inOrder(sections: List<JsonObject>) {
        changed[PlanList.Sections] = sections.mapIndexed { place, row -> JsonObject(row + ("position" to JsonPrimitive(place + 1))) }
    }

    /** A recorded answer with the lists as they are now. */
    private suspend fun <R> read(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        val lists = PlanList.entries.filter { it.question == name && it in changed }
        if (name != PlanList.Relationships.question && lists.isEmpty()) return sample.call(name, args, result)
        return when (val said = sample.call(name, args, JsonElement.serializer())) {
            is DataResult.Failure -> said
            is DataResult.Success -> {
                val now = said.value.jsonObject + lists.associate { it.key to JsonArray(changed.getValue(it)) } +
                    ("relationship_colours" to JsonObject(colors.toMap()))
                DataResult.Success(DataJson.decodeFromJsonElement(result, JsonObject(now)))
            }
        }
    }

    private suspend fun rows(list: PlanList): List<JsonObject> = changed.getOrPut(list) {
        val story = JsonObject(mapOf("story_slug" to JsonPrimitive("sample-5")))
        val answer = sample.call(list.question, story, JsonElement.serializer()) as DataResult.Success
        answer.value.jsonObject.getValue(list.key).jsonArray.map { it.jsonObject }
    }

    private suspend fun change(list: PlanList, id: String, fields: Map<String, JsonElement>) = done {
        changed[list] = rows(list).map { if (it.word("id") == id) JsonObject(it + fields) else it }
    }

    private suspend fun delete(list: PlanList, id: String, key: String): JsonObject {
        val row = rows(list).single { it.word("id") == id }
        changed[list] = rows(list) - row
        return JsonObject(done {} + (key to row))
    }

    private suspend fun putBack(list: PlanList, args: JsonObject) = done { changed[list] = rows(list) + args.getValue("removed").jsonObject }

    private inline fun done(change: () -> Unit): JsonObject {
        change()
        return JsonObject(mapOf("outcome" to JsonPrimitive("ok")))
    }

    /** The row that the database makes of a changed relationship: the first character comes first. */
    private suspend fun relationshipOf(args: JsonObject): Map<String, JsonElement> {
        val old = rows(PlanList.Relationships).single { it.word("id") == args.word("relationship_id") }
        val first = args.word("first_character_id")
        val second = listOf(old.word("from"), old.word("to")).single { it != first }
        return mapOf(
            "from" to JsonPrimitive(first),
            "to" to JsonPrimitive(second),
            "kind" to args.getValue("relationship_kind"),
            "custom_label" to args.getValue("custom_label"),
            "reverse_label" to (args["reverse_label"] ?: JsonPrimitive("")),
            "note" to args.getValue("note"),
            "cousin_degree" to (args["cousin_degree"] ?: JsonNull),
            "cousin_removed" to (args["cousin_removed"] ?: JsonNull),
        )
    }
}

/** The words under [key], or "". */
internal fun JsonObject.word(key: String): String = this[key]?.jsonPrimitive?.contentOrNull.orEmpty()
