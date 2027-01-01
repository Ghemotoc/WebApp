/*
 * An account with one recipe or how-to, for the pictures of the pages where they are written
 * (S1-E16-44).
 * Who calls it: LayoutWalk.
 * What it calls next: nothing; it answers what the editor asks and keeps what it saves.
 */
package tech.ghemotoc.android.pictures

import java.time.Instant
import java.util.concurrent.CopyOnWriteArrayList
import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.serializer
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.TableReads

internal const val DISH_PHOTO = "7d0f3c52-93a1-4b7e-8f0e-2b1a6c9d4e55"

/** @property fields the chapter's fields, as the account keeps them; "null" for none. */
internal class LayoutAccount(@Volatile var fields: String, @Volatile var layout: String, private val title: String, private var body: String = "") :
    DatabaseCalls, TableReads {
    private var version = 1

    /** The functions called, saves left out. */
    val asked = CopyOnWriteArrayList<Pair<String, JsonObject>>()

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        val sent = args ?: JsonObject(emptyMap())
        val answer = when (name) {
            "save_chapter_draft" -> {
                body = sent.getValue("body").jsonPrimitive.content
                saved()
            }
            "save_chapter_layout_fields" -> {
                fields = sent.entries.first { it.value is JsonObject }.value.toString()
                saved()
            }
            "register_chapter_picture" -> "\"$DISH_PHOTO\""
            "my_picture_states" -> """{"$DISH_PHOTO":{"state":"visible","bucket":"chapter-images","path":"step.jpg"}}"""
            "set_chapter_layout" -> {
                layout = sent.getValue("chapter_layout").jsonPrimitive.content
                "\"ok\""
            }
            else -> return DataResult.Failure(DataProblem.ServerError)
        }
        if (!name.startsWith("save_")) asked += name to sent
        return DataResult.Success(DataJson.decodeFromString(result, answer))
    }

    private fun saved(): String {
        version += 1
        return """{"status":"saved","version":$version}"""
    }

    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> =
        DataResult.Success(emptyList())

    override suspend fun <R> rowsWhere(table: String, columns: String, column: String, value: String, row: KSerializer<R>): DataResult<List<R>> {
        val rows = when (table) {
            "feature_flags" -> """[{"key":"$value","is_enabled":true}]"""
            else -> """[{"id":"c-4","code":"$value","status":"draft","position":4,"layout":"$layout","draft_layout_fields":$fields,
                "draft_title":"$title","draft_version":$version,
                "draft_body":${DataJson.encodeToString(String.serializer(), body)},"draft_saved_at":"${Instant.now()}",
                "stories":{"slug":"stairs","title":"The Kitchen on Six","play_cast":[],"categories":{"slug":"nonfiction_essays"},
                "chapters":[{"position":1},{"position":4}]}}]"""
        }
        return DataResult.Success(DataJson.decodeFromString(ListSerializer(row), rows))
    }
}

/** A recipe with everything in it. */
internal val WHOLE_RECIPE = """{"picture":{"id":"$DISH_PHOTO","alt":"A round loaf on a wooden board."},
    "serves":{"amount":8,"unit":"slices"},"prep_minutes":20,"cook_minutes":45,"rest_minutes":720,
    "ingredients":[{"heading":"For the starter"},{"quantity":150,"unit":"g","item":"rye flour","note":"sifted"},
    {"quantity":150,"unit":"ml","item":"water"},{"heading":"For the dough"},{"quantity":500,"unit":"g","item":"strong white flour"},
    {"quantity":1.5,"unit":"tsp","item":"salt"},{"unit":"to_taste","item":"caraway seeds"}],
    "steps":[{"text":"Mix the starter and leave it on the counter until it smells sour.","timer_minutes":720},
    {"text":"Knead everything together until the dough is smooth.","timer_minutes":10,"picture":{"id":"$DISH_PHOTO","alt":"Smooth dough."}},
    {"text":"Bake until the crust is dark."}],
    "tips":["A cold oven works too, with ten more minutes."],
    "story_behind":"Mrs. Pop on the sixth floor gave us the starter the week the lift stopped.",
    "allergens":["gluten","sesame"],"diet":["vegetarian","vegan"]}"""

/** A how-to with everything in it. */
internal val WHOLE_HOW_TO = """{"picture":{"id":"$DISH_PHOTO","alt":"A shelf over a door."},
    "difficulty":"some_practice","total_minutes":150,"makes":"One shelf, 80 cm wide",
    "materials":[{"quantity":1,"unit":"board","item":"pine","note":"80 by 20 cm"},{"quantity":2,"item":"brackets"},{"quantity":8,"item":"screws"}],
    "tools":["A drill","A spirit level"],"safety_notes":"Check for wires in the wall before drilling.",
    "steps":[{"text":"Mark the height of both brackets.","check":"The marks are level."},{"text":"Drill the holes and put in the plugs."}],
    "story_behind":"Built for the books that came with the flat.","risky_work":true}"""
