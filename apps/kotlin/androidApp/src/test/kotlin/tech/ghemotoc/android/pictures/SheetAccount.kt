/*
 * An account with one character and marketing notes (S1-E16-41). It keeps what is sent to it, so
 * SheetWalk can see what a tap did.
 * Who calls it: SheetWalk.kt.
 * What it calls next: nothing; it answers like the database functions of the same name.
 */
package tech.ghemotoc.android.pictures

import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.buildJsonArray
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import kotlinx.serialization.json.put
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls

private fun detail(id: String, name: String, sheetGroup: String?, ownGroup: String?): JsonObject = buildJsonObject {
    put("id", id)
    put("name", name)
    put("is_hidden", false)
    put("sheet_group", sheetGroup)
    put("own_group", ownGroup)
}

/** The account. */
internal class SheetAccount : DatabaseCalls {
    /** The ready-made lines of Ana's sheet. */
    @Volatile var sheet: Map<String, JsonElement> = mapOf(
        "summary" to JsonPrimitive("Repairs the lifts at night."),
        "age_or_born" to JsonPrimitive("34"),
        "voice" to JsonPrimitive("Short sentences. Never swears."),
    )

    /** What stands in the writer's own details, by ID. */
    @Volatile var ownValues: Map<String, JsonElement> = mapOf("d1" to JsonPrimitive("214"), "d2" to JsonPrimitive("Hears radios that are off."))

    /** The writer's own details. */
    @Volatile var details: List<JsonObject> = listOf(detail("d1", "Locker number", "basics", null), detail("d2", "Gift", null, "Magic"))

    /** What the picture shows. */
    @Volatile var pictureWords = "A woman with a lamp."

    /** The ready-made marketing notes. */
    @Volatile var notes: Map<String, JsonElement> = mapOf("back_cover_blurb" to JsonPrimitive("A lift that listens, and the woman who answers."))

    /** The writer's own marketing notes. */
    @Volatile var ownNotes: List<JsonObject> = emptyList()

    /** The blurb on the story page. */
    @Volatile var storyBlurb = ""

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        val answer = read(name) ?: if (change(name, args.orEmpty())) """{"outcome":"ok"}""" else null
        // The frame around the page asks for more, such as the count on Inbox.
        return if (answer == null) DataResult.Failure(DataProblem.ServerError) else DataResult.Success(DataJson.decodeFromString(result, answer))
    }

    /** What the pages ask, which changes nothing. */
    private fun read(name: String): String? = when (name) {
        "story_cast" -> cast()
        "story_plan_visibility" -> """{"outcome":"ok","items":{}}"""
        "story_marketing" -> """{"outcome":"ok","notes":${JsonObject(notes)},"own_details":${buildJsonArray { ownNotes.forEach(::add) }}}"""
        else -> null
    }

    private fun cast(): String = """{"outcome":"ok","story":{"id":"st1","slug":"lift","title":"Under the Lift"},
        "characters":[{"id":"c1","name":"Ana Dalca","role":"protagonist","sheet":${JsonObject(sheet)},"custom_values":${JsonObject(ownValues)},
            "picture":{"state":"waiting_for_person"},"picture_alt":${JsonPrimitive(pictureWords)}}],
        "relationships":[],"chapters":[],"fields":${buildJsonArray { details.forEach(::add) }}}"""

    /** Does what a function does. @return false for one this account doesn't know. */
    private fun change(name: String, args: Map<String, JsonElement>): Boolean {
        fun sent(key: String): String? = (args[key] as? JsonPrimitive)?.contentOrNull
        when (name) {
            "update_story_character" -> changeCharacter(args.getValue("changes").jsonObject)
            "add_character_detail" -> details = details + detail("d9", sent("field_name").orEmpty(), sent("sheet_group"), sent("own_group"))
            "update_character_field" -> details = details.map { if (it.idText() == sent("field_id")) JsonObject(it + args.getValue("changes").jsonObject) else it }
            "rename_character_detail_group" -> details = details.map { old ->
                val isInGroup = old["own_group"] == JsonPrimitive(sent("group_name"))
                if (isInGroup) JsonObject(old + ("own_group" to JsonPrimitive(sent("new_name")))) else old
            }
            "update_story_marketing" -> notes = notes + args.getValue("changes").jsonObject
            "add_marketing_detail" -> ownNotes = ownNotes + JsonObject(mapOf("id" to JsonPrimitive("m1"), "name" to JsonPrimitive(sent("detail_name")), "text" to JsonPrimitive("")))
            "update_marketing_detail" -> ownNotes = ownNotes.map { JsonObject(it + args.getValue("changes").jsonObject) }
            "delete_marketing_detail" -> ownNotes = emptyList()
            "update_my_story" -> storyBlurb = args.getValue("changes").jsonObject.getValue("blurb").jsonPrimitive.content
            else -> return false
        }
        return true
    }

    private fun changeCharacter(changes: JsonObject) {
        changes["sheet"]?.let { sheet = sheet + it.jsonObject }
        changes["custom"]?.let { ownValues = ownValues + it.jsonObject }
        changes["picture_alt"]?.let { pictureWords = it.jsonPrimitive.content }
    }

    private fun JsonObject.idText(): String = getValue("id").jsonPrimitive.content
}
