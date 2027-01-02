/*
 * A stand-in for the database in the Library's tests (APPS-LIB-1): it keeps one shelf, so a test
 * sees what a change left behind, and prepared answers for the rest.
 * Who calls it: every test in this folder.
 */
package tech.ghemotoc.android.library

import kotlinx.coroutines.CompletableDeferred
import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.booleanOrNull
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.intOrNull
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.android.home.storyJson
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls

/** One call: the function's name and what it was sent. */
class LibraryCall(val name: String, val args: JsonObject?) {
    /** An argument as text, or null. */
    fun text(argument: String): String? = args?.get(argument)?.jsonPrimitive?.contentOrNull
}

/** Stories "s1" to "s[count]", newest first. */
fun slugs(count: Int): List<String> = (1..count).map { "s$it" }

/**
 * The database.
 *
 * @property onShelf the stories on the shelf "night".
 * @property answers the JSON for the functions that only read; change it to change the next answer.
 * @property failures the functions that fail, and how.
 */
class FakeLibraryDatabase(var onShelf: List<String> = listOf("salt", "poppy")) : DatabaseCalls {
    val calls = mutableListOf<LibraryCall>()
    val failures = mutableMapOf<String, DataResult.Failure>()
    val answers = mutableMapOf(
        "my_library" to """{"counts":{"reading":2,"saved":1,"finished":0},"continue_reading":[],"places":{}}""",
        "my_follows" to """{"writers":[{"handle":"inkwolf","display_name":"inkwolf"}],"stories":[],
            "genres":["poetry"],"tags":["sea"]}""",
        "my_reading_habit" to "null",
        "my_reading_goal" to """{"is_shown":true,"goal":null,"finished_this_month":0}""",
        "age_band" to "\"18_plus\"",
        "create_reading_list" to """{"id":"new"}""",
    )
    var shelfName = "Night"
    var isShelfThere = true

    /** While set, the next call waits for it, so a test sees the page before the answer. */
    var gate: CompletableDeferred<Unit>? = null

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        val call = LibraryCall(name, args)
        calls.add(call)
        gate?.await()
        failures[name]?.let { return it }
        return DataResult.Success(DataJson.decodeFromString(result, answerTo(call)))
    }

    /** How often a function was called. */
    fun timesCalled(name: String): Int = calls.count { it.name == name }

    /** The shelf's functions act on the kept shelf; the rest answer what was prepared. */
    private fun answerTo(call: LibraryCall): String = when (call.name) {
        "my_reading_lists" -> if (isShelfThere) "[${shelfJson()},$OTHER_SHELF]" else "[]"
        "reading_list" -> if (isShelfThere) shelfJson() else "null"
        "browse_stories" -> pageOf(call)
        "set_story_in_reading_list" -> outcome { setStory(call) }
        "update_reading_list" -> outcome { shelfName = call.text("new_name") ?: shelfName }
        "delete_reading_list" -> outcome { isShelfThere = false }
        else -> answers.getValue(call.name)
    }

    /** Runs a change and answers as the database does. */
    private fun outcome(change: () -> Unit): String {
        if (!isShelfThere) return """{"outcome":"not_found"}"""
        change()
        return """{"outcome":"ok"}"""
    }

    /** Puts a story on the shelf "night" or takes it off; other shelves aren't kept. */
    private fun setStory(call: LibraryCall) {
        if (call.text("list_id") != "night") return
        val slug = call.text("story_slug").orEmpty()
        val isIn = call.args?.get("is_in")?.jsonPrimitive?.booleanOrNull == true
        onShelf = if (isIn) listOf(slug) + onShelf.minus(slug) else onShelf.minus(slug)
    }

    /** One page of stories, 21 unless the app asked for more. */
    private fun pageOf(call: LibraryCall): String {
        val offset = call.args?.get("page_offset")?.jsonPrimitive?.intOrNull ?: 0
        val size = call.args?.get("page_size")?.jsonPrimitive?.intOrNull ?: 21
        val page = onShelf.drop(offset).take(size).joinToString(",") { storyJson(it) }
        return """{"total":${onShelf.size},"stories":[$page]}"""
    }

    private fun shelfJson(): String {
        val entries = onShelf.joinToString(",") { """{"slug":"$it","title":"Story $it"}""" }
        return """{"id":"night","name":"$shelfName","is_public":false,"is_own":true,
            "story_count":${onShelf.size},"covers":[],"entries":[$entries]}"""
    }

    private companion object {
        const val OTHER_SHELF = """{"id":"sea","name":"Sea","is_own":true,"story_count":0,"covers":[]}"""
    }
}

/** A refusal as the database sends it. */
fun refused(hint: String) = DataResult.Failure(DataProblem.Refused, hint)

/** No connection. */
val offline = DataResult.Failure(DataProblem.Offline)
