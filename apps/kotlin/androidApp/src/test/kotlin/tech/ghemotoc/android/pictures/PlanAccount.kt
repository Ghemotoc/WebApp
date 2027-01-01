/*
 * An account whose story has a chapter with a plan (S1-E16-41). It keeps what is sent to it, so
 * PlanWalk can see what a tap did.
 * Who calls it: PlanWalk.kt.
 * What it calls next: nothing; it answers like the database functions of the same name.
 */
package tech.ghemotoc.android.pictures

import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.buildJsonArray
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import kotlinx.serialization.json.put
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.TableReads

private const val PEOPLE = """[{"id":"c1","name":"Ana Dalca"},{"id":"c2","name":"The night porter"},{"id":"c3","name":"Mr. Weiss"}]"""

private fun scene(id: String, title: String, status: String, teller: String?): JsonObject = buildJsonObject {
    put("id", id)
    put("title", title)
    put("status", status)
    put("pov_character_id", teller)
    put("summary", "")
}

/** The account. */
internal class PlanAccount : DatabaseCalls, TableReads {
    /** True while no change reaches the account. */
    @Volatile var isOffline = false

    /** The plan's fields. */
    @Volatile var plan: Map<String, JsonElement> = mapOf(
        "kind" to JsonPrimitive("chapter"),
        "planning_status" to JsonPrimitive("drafting"),
        "pov_character_id" to JsonPrimitive("c1"),
        "pov_is_narrator" to JsonPrimitive(false),
        "act_id" to JsonPrimitive("a1"),
        "word_target" to JsonPrimitive(2000),
        "world_date" to JsonPrimitive("A Thursday in March"),
        "world_sort" to JsonPrimitive(4),
        "location" to JsonPrimitive(""),
        "summary" to JsonPrimitive("Ana hears the radio in the porter’s lodge. The voice on it is hers."),
    )

    /** Who is in the chapter. */
    @Volatile var present: Set<String> = setOf("c1", "c2")

    /** The scenes in their order. */
    @Volatile var scenes: List<JsonObject> = listOf(
        scene("s1", "The porter’s lodge", "done", "c1"),
        scene("s2", "Between floors", "idea", null),
    )

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        val answer = read(name) ?: if (isOffline) return DataResult.Failure(DataProblem.Offline) else change(name, args.orEmpty())
        // The frame around the page asks for more, such as the count on Inbox.
        return if (answer == null) DataResult.Failure(DataProblem.ServerError) else DataResult.Success(DataJson.decodeFromString(result, answer))
    }

    /** What the pages ask, which changes nothing. */
    private fun read(name: String): String? = when (name) {
        "age_band" -> "\"18_plus\""
        "chapter_plan" -> planAnswer()
        "atlas_section_counts" -> """{"outcome":"ok","category_slug":"fiction","areas":["characters","storyline"],"characters":3,"storyline":1}"""
        "story_storyline" -> """{"outcome":"ok","title":"Under the Lift","acts":[{"id":"a1","name":"Going up","position":1}],"events":[],
            "chapters":[{"code":"c4","title":"The night porter","position":4,"kind":"chapter","status":"draft","act_id":"a1"}]}"""
        else -> null
    }

    private fun planAnswer(): String {
        val numbered = scenes.mapIndexed { index, scene -> JsonObject(scene + ("position" to JsonPrimitive(index + 1))) }
        return """{"outcome":"ok","plan":${JsonObject(plan)},"present":${present.map { "\"$it\"" }},
            "scenes":${buildJsonArray { numbered.forEach(::add) }},"characters":$PEOPLE,"acts":[{"id":"a1","name":"Going up","position":1}]}"""
    }

    /** What a function changes, and its answer. */
    private fun change(name: String, args: Map<String, JsonElement>): String? {
        fun sent(key: String) = args.getValue(key).jsonPrimitive.content
        when (name) {
            "update_chapter_plan" -> plan = plan + args.getValue("changes").jsonObject.mapValues { (name, value) -> if (name.endsWith("_id") && value == JsonPrimitive("")) JsonNull else value }
            "set_chapter_character_present" -> {
                val id = sent("character_id")
                present = if (sent("is_present") == "true") present + id else present - id
            }
            "add_chapter_scene" -> {
                scenes = scenes + scene("s9", sent("scene_title"), "idea", null)
                return """{"outcome":"ok","id":"s9","position":${scenes.size}}"""
            }
            "update_chapter_scene" -> scenes = scenes.map { if (it.idText() == sent("scene_id")) JsonObject(it + args.getValue("changes").jsonObject) else it }
            "move_chapter_scene" -> {
                val moved = scenes.first { it.idText() == sent("scene_id") }
                val place = sent("new_position").toDouble().toInt() - 1
                scenes = (scenes - moved).toMutableList().apply { add(place, moved) }
            }
            "delete_chapter_scene" -> scenes = scenes.filterNot { it.idText() == sent("scene_id") }
            else -> return null
        }
        return """{"outcome":"ok"}"""
    }

    private fun JsonObject.idText(): String = getValue("id").jsonPrimitive.content

    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> = when (table) {
        // Without a username writing would be off.
        "profiles" -> decoded(row, """{"handle":"ana","pen_name":"Ana Marin"}""")
        else -> DataResult.Success(emptyList())
    }

    override suspend fun <R> rowsWhere(table: String, columns: String, column: String, value: String, row: KSerializer<R>): DataResult<List<R>> =
        when (table) {
            "chapters" -> decoded(row, CHAPTER)
            else -> DataResult.Success(emptyList())
        }

    private fun <R> decoded(row: KSerializer<R>, answer: String): DataResult<List<R>> =
        DataResult.Success(DataJson.decodeFromString(ListSerializer(row), "[$answer]"))
}

private const val CHAPTER = """{"code":"c4","status":"draft","position":4,"draft_title":"The night porter","draft_version":1,
    "draft_body":"The lift stopped.","draft_saved_at":"2026-12-28T09:10:00Z",
    "stories":{"slug":"lift","title":"Under the Lift","chapters":[{"position":1},{"position":2},{"position":3},{"position":4}]}}"""
