/*
 * A stand-in for the database in Home's tests (APPS-HUB-1): one prepared answer per call.
 * Who calls it: HomeRepositoryTest and HomeLoaderTest.
 */
package tech.ghemotoc.android.home

import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls

/** A story as the database sends it, with a field the app doesn't know. */
fun storyJson(slug: String): String =
    """{"id":"id-$slug","slug":"$slug","title":"Story $slug","writer":{"handle":"inkwolf","display_name":"inkwolf","rank":null},
    "cover":{"kind":"automatic"},"chapter_count":3,"last_chapter_published_at":"2026-12-22T10:00:00.12+00:00","new_field":1}"""

/** A list with one story per slug. */
fun listJson(vararg slugs: String): String =
    """{"total":${slugs.size},"stories":[${slugs.joinToString(",") { storyJson(it) }}],"popular_in":null}"""

/**
 * Answers by name: "my_discover_cards", or the list kind for browse_stories ("following").
 *
 * @property answers the JSON for each name; change it to change the next answer.
 * @property problems the names that fail, and how.
 */
class FakeHomeDatabase(
    val answers: MutableMap<String, String> = mutableMapOf(),
    val problems: MutableMap<String, DataProblem> = mutableMapOf(),
) : DatabaseCalls {
    /** The names asked for, in order. */
    val asked = mutableListOf<String>()

    /** The languages asked for, by list kind. */
    val languages = mutableMapOf<String, String?>()

    /** What came with the last question, by name. */
    val sent = mutableMapOf<String, JsonObject?>()

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        val kind = args?.get("list_kind")?.jsonPrimitive?.contentOrNull ?: name
        asked.add(kind)
        sent[kind] = args
        languages[kind] = args?.get("language")?.jsonPrimitive?.contentOrNull
        problems[kind]?.let { return DataResult.Failure(it) }
        return DataResult.Success(DataJson.decodeFromString(result, answers.getValue(kind)))
    }
}

/** A database for a member who follows a writer and has started a story. */
fun memberDatabase() = FakeHomeDatabase(
    mutableMapOf(
        "my_discover_cards" to """{"continue_reading":{"story":${storyJson("salt")},
            "place":{"chapter_code":"c-14","percent":60,"kind":"chapter","kind_number":14,"next_code":"c-15"}},
            "draft":null,"may_write":true}""",
        "my_reading_languages" to "null",
        "following" to listJson("salt", "poppy"),
        "trending" to listJson("ferry", "f2", "f3", "f4", "f5"),
        "completed" to listJson("ward", "w2", "w3", "w4", "w5"),
        "my_member_hints" to """{"is_shown":true,"joined_on":"2026-01-02","today":"2026-12-23","hints":[]}""",
        "because_you_read" to """{"source":null,"stories":[]}""",
        "landing_passage" to """{"passage":"I am no bird.","story_slug":"eyre","story_title":"Jane Eyre","author":"Charlotte Brontë",
            "chapter_code":"c-23","chapter_title":"Chapter 23","choices":[]}""",
    ),
)
