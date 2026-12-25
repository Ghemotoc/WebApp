/*
 * A chapter's standing in a fake account, for the publishing tests (S1-E16-14). It follows the
 * rules of publish_chapter(), schedule_chapter() and the others closely enough to test the app;
 * the database's own tests check the rules themselves.
 * Who calls it: ChapterPublisherTest.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.delay
import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.addJsonObject
import kotlinx.serialization.json.buildJsonArray
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.jsonPrimitive
import kotlinx.serialization.json.put
import kotlinx.serialization.json.putJsonObject

/** One chapter that can go out, beside the text [writing] holds. */
class FakePublishing(private val writing: FakeWritingAccount) : DatabaseCalls, TableReads {
    var status = "draft"
    var scheduledFor: String? = null
    var layout = "prose"
    var visibility = "public"
    var isLast = false

    /** What readers see. */
    var publishedBody: String? = null

    /** When set, every step is answered with this and changes nothing. */
    var refusal: String? = null

    /** When set, every question fails with it. */
    var problem: DataProblem? = null

    /** When true, the next step arrives but its answer is lost on the way back. */
    var losesTheNextAnswer = false

    /** When true, the mark and the followers can't be read. */
    var hasNoExtras = false

    /** How long a step takes. */
    var delayInMillis = 0L

    /** The steps that arrived, with what they were given. */
    val steps = mutableListOf<Pair<String, JsonObject>>()

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        problem?.let { return DataResult.Failure(it) }
        val answer = when (name) {
            "my_chapter_last_state" -> if (hasNoExtras) null else mark()
            "chapter_followers_to_tell" -> if (hasNoExtras) null else JsonPrimitive(12)
            else -> {
                delay(delayInMillis)
                steps.add(name to requireNotNull(args))
                buildJsonObject { put("outcome", refusal ?: takeStep(name, args)) }
            }
        }
        if (name.isStep && losesTheNextAnswer) {
            losesTheNextAnswer = false
            return DataResult.Failure(DataProblem.Offline)
        }
        if (answer == null) return DataResult.Failure(DataProblem.ServerError)
        return DataResult.Success(DataJson.decodeFromJsonElement(result, answer))
    }

    private val String.isStep get() = this != "my_chapter_last_state" && this != "chapter_followers_to_tell"

    private fun mark(): JsonElement = buildJsonObject {
        put("number", 4)
        put("is_last", isLast)
        put("can_mark", true)
        put("original_is_last", false)
    }

    /** Changes the chapter as the database does. @return its outcome. */
    private fun takeStep(name: String, args: JsonObject): String {
        val needs = when (name) {
            "publish_chapter", "schedule_chapter" -> setOf("draft", "scheduled")
            "cancel_schedule" -> setOf("scheduled")
            "set_chapter_last" -> setOf("scheduled", "published")
            else -> setOf("published")
        }
        if (status !in needs) return "wrong_state"
        when (name) {
            "publish_chapter" -> publish()
            "schedule_chapter" -> {
                status = "scheduled"
                scheduledFor = args.getValue("publish_at").jsonPrimitive.content
            }
            "cancel_schedule" -> {
                status = "draft"
                scheduledFor = null
            }
            "set_chapter_last" -> isLast = args.getValue("is_last").jsonPrimitive.content == "true"
            "update_published_chapter" -> publishedBody = writing.body
            "unpublish_chapter" -> status = "draft"
        }
        return "ok"
    }

    private fun publish() {
        status = "published"
        scheduledFor = null
        publishedBody = writing.body
    }

    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> =
        rowsWhere(table, columns, "", "", row)

    override suspend fun <R> rowsWhere(
        table: String,
        columns: String,
        column: String,
        value: String,
        row: KSerializer<R>,
    ): DataResult<List<R>> {
        problem?.let { return DataResult.Failure(it) }
        val chapter = buildJsonArray {
            addJsonObject {
                put("status", status)
                put("layout", layout)
                put("scheduled_for", scheduledFor)
                putJsonObject("stories") { put("visibility", visibility) }
            }
        }
        return DataResult.Success(DataJson.decodeFromJsonElement(ListSerializer(row), chapter))
    }
}
