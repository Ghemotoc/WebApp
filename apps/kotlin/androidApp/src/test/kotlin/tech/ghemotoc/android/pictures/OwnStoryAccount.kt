/*
 * An account that keeps one story and changes it the way the database does (S1-E16-35).
 * Who calls it: OwnStoryWalk.
 * What it calls next: nothing.
 */
package tech.ghemotoc.android.pictures

import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.TableReads

private const val OK = """{"outcome":"ok"}"""

/** A story with a published chapter and a draft. */
internal fun storyRow(title: String, category: String = "fiction"): JsonObject = DataJson.parseToJsonElement(
    """{"id":"0b9f0f6e-0000-4000-8000-000000000001","slug":"harbor","title":"$title","blurb":"A town that never sleeps, and the woman who keeps its light.",
    "language_code":"en","cover_kind":"automatic","completion_status":"ongoing","visibility":"public","is_app_only":false,
    "hidden_in_countries":[],"set_in_countries":["RO"],"comments_enabled":true,"comment_audience":"everyone","rating":"all_ages",
    "ai_disclosure":"no_ai","rating_reasons":[],"created_at":"2026-12-01T10:00:00Z","categories":{"slug":"$category"},
    "story_tags":[{"tags":{"name":"sea"}},{"tags":{"name":"found family"}}],
    "chapters":[
      {"code":"ch1","position":1,"status":"published","draft_title":"The lamp","first_published_at":"2026-12-02T10:00:00Z","draft_saved_at":"2026-12-02T10:00:00Z"},
      {"code":"ch2","position":2,"status":"draft","draft_title":"Low water","draft_saved_at":"2026-12-20T10:00:00Z"}]}""",
).jsonObject

/** The account. @property story its story, or null before the first one. */
internal class OwnStoryAccount(@Volatile var story: JsonObject? = null) : DatabaseCalls, TableReads {
    /** True while no change reaches the account. */
    @Volatile var isOffline = false

    /** Every function that was called with what was sent. */
    val sent: MutableMap<String, JsonObject> = java.util.concurrent.ConcurrentHashMap()

    /** One word or number of the story. */
    fun has(column: String): String? = (story?.get(column) as? JsonPrimitive)?.contentOrNull

    /** The story was deleted on [day] (ISO 8601). */
    fun deletedOn(day: String) = change("deleted_at", JsonPrimitive(day))

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        val reading = readings[name]
        if (reading != null) return DataResult.Success(DataJson.decodeFromString(result, reading))
        if (isOffline) return DataResult.Failure(DataProblem.Offline)
        // The frame around the page asks for more, such as the count on Inbox.
        if (name !in changes) return DataResult.Failure(DataProblem.ServerError)
        sent[name] = args ?: JsonObject(emptyMap())
        return DataResult.Success(DataJson.decodeFromString(result, carryOut(name, sent.getValue(name))))
    }

    /** What a function does to the story, and its answer. */
    private fun carryOut(name: String, args: JsonObject): String {
        when (name) {
            "create_story" -> {
                story = storyRow(args.getValue("title").jsonPrimitive.content, args.getValue("category_slug").jsonPrimitive.content).with("chapters", JsonArray(emptyList()))
                return """{"outcome":"ok","slug":"harbor"}"""
            }
            "create_chapter" -> return """{"outcome":"ok","code":"ch1"}"""
            "update_my_story" -> args.getValue("changes").jsonObject.forEach { (column, value) -> change(column, value) }
            "set_my_story_visibility" -> change("visibility", args.values.first { it.jsonPrimitive.content != "harbor" })
            "set_my_story_genres" -> change("genre_slugs", args.getValue("wanted_genres"))
            "set_my_story_moods" -> change("mood_slugs", args.getValue("wanted_moods"))
            "delete_my_story" -> change("deleted_at", JsonPrimitive(kotlin.time.Clock.System.now().toString()))
            "restore_my_story" -> change("deleted_at", JsonNull)
            "set_chapter_rating" -> return "\"ok\""
        }
        return OK
    }

    private fun change(column: String, value: JsonElement) {
        story = story?.with(column, value)
    }

    private fun JsonObject.with(column: String, value: JsonElement): JsonObject = JsonObject(this + (column to value))

    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> = when (table) {
        "stories" -> decoded(row, listOfNotNull(story))
        // Without a username writing would be off.
        "profiles" -> decoded(row, listOf(DataJson.parseToJsonElement("""{"handle":"ana","pen_name":"Ana Marin"}""")))
        "genres" -> decoded(row, listOf("Fantasy" to "all_ages", "Mystery" to "all_ages", "Erotica" to "18_plus").map { (name, rating) -> genre(name, rating) })
        "moods" -> decoded(row, listOf("Sad", "Scary", "Cosy").map(::mood))
        else -> DataResult.Success(emptyList())
    }

    override suspend fun <R> rowsWhere(table: String, columns: String, column: String, value: String, row: KSerializer<R>): DataResult<List<R>> =
        when (table) {
            "stories" -> decoded(row, listOfNotNull(story.takeIf { it?.get(column)?.jsonPrimitive?.content == value }))
            "tags" -> decoded(row, listOf("sea", "found family", "slow burn", "Romania", "ghosts").map(::knownTag))
            "chapters" -> decoded(row, listOf(editorRow(value)))
            "feature_flags" -> decoded(row, listOf(DataJson.parseToJsonElement("""{"key":"$value","is_enabled":true}""")))
            else -> DataResult.Success(emptyList())
        }

    private fun knownTag(name: String): JsonElement = DataJson.parseToJsonElement("""{"name":"$name","is_recommended":true}""")

    private fun genre(name: String, rating: String): JsonElement =
        DataJson.parseToJsonElement("""{"slug":"${name.lowercase()}","name_en":"$name","name_ro":"$name","minimum_rating":"$rating"}""")

    private fun mood(name: String): JsonElement =
        DataJson.parseToJsonElement("""{"slug":"${name.lowercase()}","name_en":"$name","name_ro":"$name","position":1}""")

    private fun editorRow(code: String): JsonElement = buildJsonObject {
        put("code", JsonPrimitive(code))
        put("position", JsonPrimitive(1))
        put("draft_version", JsonPrimitive(1))
        put("draft_body", JsonPrimitive(""))
        put("stories", DataJson.parseToJsonElement("""{"slug":"harbor","title":"${has("title")}","chapters":[{"position":1}]}"""))
    }

    private fun <R> decoded(row: KSerializer<R>, rows: List<JsonElement>) =
        DataResult.Success(DataJson.decodeFromJsonElement(ListSerializer(row), JsonArray(rows)))

    private companion object {
        /** The functions that make or change a story. */
        val changes = setOf(
            "create_story", "create_chapter", "update_my_story", "set_my_story_visibility", "set_my_story_app_only",
            "set_my_story_cover_look", "set_my_story_set_in_countries", "set_my_story_hidden_countries", "set_story_class",
            "set_my_story_genres", "set_my_story_moods",
            "delete_my_story", "restore_my_story", "set_chapter_rating",
        )

        /** What the pages ask and nothing changes. */
        val readings = mapOf(
            "age_band" to "\"18_plus\"",
            "story_list_genres" to """[{"slug":"mystery","story_count":4}]""",
            "world_language_codes" to """["en","ro","sv","de","fr","ja"]""",
            "story_class_share" to """{"class_only":false,"class":null,"choices":[{"slug":"8b","name":"Class 8B"}]}""",
        )
    }
}
