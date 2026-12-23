/*
 * A stand-in for the database in the tests of the writer's page (APPS-HUB-6).
 * Who calls it: WriterLoaderTest and WriterShelvesTest.
 */
package tech.ghemotoc.android.writer

import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonObject
import tech.ghemotoc.android.search.Question
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls

/** A story of the writer, as get_writer_profile() sends it. */
private fun storyJson(slug: String): String =
    """{"id":"id-$slug","slug":"$slug","title":"$slug","category_slug":"novel","completion_status":"completed",
       "rating":"13_plus","chapter_count":15,"cover":{},"last_chapter_published_at":null}"""

/** The profile of @inkwolf with four stories; none for a reader who blocks them. */
fun profileJson(isMe: Boolean = false, iBlocked: Boolean = false): String {
    val stories = if (iBlocked) "" else listOf("salt", "lift", "square", "brine").joinToString(",", transform = ::storyJson)
    return """{"handle":"inkwolf","display_name":"Ink Wolf","pen_name":"Ink Wolf","bio":"","headline":"Mines and choirs.",
        "website_url":null,"is_limited":false,"is_me":$isMe,"i_blocked":$iBlocked,"can_message":false,
        "counts":{"stories":4},"stories":[$stories]}"""
}

/** Answers each function from [answers], or with its problem from [problems]. */
class FakeWriterDatabase : DatabaseCalls {
    val answers = mutableMapOf(
        "get_writer_profile" to profileJson(),
        "profile_avatar_look" to """{"recipe":null,"initials_colour":"sage"}""",
        "writer_follow_state" to """{"follower_count":1284,"following":false}""",
        "profile_activity" to """{"following":3,"public_bookshelves":2,"post_count":0,"recent_posts":[],"spaces":[]}""",
        "set_block" to "false",
    )
    val problems = mutableMapOf<String, DataProblem>()

    /** The questions, in order. */
    val questions = mutableListOf<Question>()

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        questions += Question(name, args)
        problems[name]?.let { return DataResult.Failure(it) }
        return DataResult.Success(DataJson.decodeFromString(result, answers.getValue(name)))
    }
}
