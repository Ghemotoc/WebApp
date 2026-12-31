/*
 * A stand-in for the account a chapter is saved in (S1-E16-13): it keeps one chapter and follows the
 * version rule of save_chapter_draft() and save_chapter_layout_fields().
 * Who calls it: ChapterSaverTest, ChapterPublisherTest, ChapterShaperTest and ChapterFieldsTest.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.buildJsonArray
import kotlinx.serialization.json.addJsonObject
import kotlinx.serialization.json.double
import kotlinx.serialization.json.int
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.jsonPrimitive
import kotlinx.serialization.json.put
import kotlinx.serialization.json.putJsonArray
import kotlinx.serialization.json.putJsonObject

/** One chapter in the account, and how the connection behaves. */
class FakeWritingAccount : DatabaseCalls, TableReads {
    var title = "The night porter"
    var body = "It rained."
    var version = 3

    /** When set, every question fails with it. */
    var problem: DataProblem? = null

    /** When true, a save arrives but its answer is lost on the way back. */
    var losesTheNextAnswer = false

    /** When set, a save is answered with this status and changes nothing. */
    var status: String? = null

    /** How long a save takes. */
    var delayInMillis = 0L

    /** The texts sent, in order. */
    val sent = mutableListOf<String>()

    /** The texts put in History, in order. */
    val history = mutableListOf<String>()

    /** What History answers. */
    var historyStatus = "kept"

    /** What bringing an earlier version back answers; "saved" puts [earlierBody] in the draft. */
    var restoreStatus = "saved"
    var earlierBody = "It snowed."
    /** What the set_* functions answer, and what each was sent, in order (S1-E16-43). */
    var changeAnswer = "ok"
    val changes = mutableListOf<Pair<String, JsonObject>>()

    /** What the chapter is. Three plain chapters come before it, so a prologue is number 1. */
    var kind = "chapter"
    var layout = "prose"

    /** The play's cast as the account keeps it. */
    var cast: String = "null"

    /** The recipe's or how-to's fields as the account keeps them, and those of an earlier version (S1-E16-44). */
    var fields: JsonElement = JsonNull
    var earlierFields: JsonElement = JsonNull

    /** The fields sent, in order, and what happens to them on the way. */
    val sentFields = mutableListOf<JsonElement>()
    var fieldsProblem: DataProblem? = null

    /** The story's category, and whether recipes are switched on. */
    var category = "nonfiction_essays"
    var hasRecipes = true

    /** How often the chapter was read. */
    var reads = 0

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        if (name == "keep_unpicked_chapter_version") return keepInHistory(requireNotNull(args), result)
        if (name == "restore_chapter_version") return restore(requireNotNull(args), result)
        if (name == "save_chapter_layout_fields") return saveFields(requireNotNull(args), result)
        if (name.startsWith("set_")) return change(name, requireNotNull(args), result)
        val text = requireNotNull(args).getValue("body").jsonPrimitive.content
        sent.add(text)
        delay(delayInMillis)
        problem?.let { return DataResult.Failure(it) }
        val answer = save(text, args)
        if (losesTheNextAnswer) {
            losesTheNextAnswer = false
            return DataResult.Failure(DataProblem.Offline)
        }
        return DataResult.Success(DataJson.decodeFromJsonElement(result, answer))
    }

    private fun <R> change(name: String, args: JsonObject, result: KSerializer<R>): DataResult<R> {
        problem?.let { return DataResult.Failure(it) }
        changes += name to args
        if (changeAnswer == "ok") {
            args["chapter_kind"]?.let { kind = it.jsonPrimitive.content }
            args["chapter_layout"]?.let { layout = it.jsonPrimitive.content }
        }
        return DataResult.Success(DataJson.decodeFromJsonElement(result, JsonPrimitive(changeAnswer)))
    }

    /** Without words it keeps the account's own text, as the database does. */
    private suspend fun <R> keepInHistory(args: JsonObject, result: KSerializer<R>): DataResult<R> {
        delay(delayInMillis)
        problem?.let { return DataResult.Failure(it) }
        if (historyStatus == "kept") history.add(args["unpicked_body"]?.jsonPrimitive?.contentOrNull ?: body)
        val answer = JsonObject(mapOf("status" to JsonPrimitive(historyStatus)))
        return DataResult.Success(DataJson.decodeFromJsonElement(result, answer))
    }

    /** The version rule of restore_chapter_version(): the draft must be the one the writer saw. */
    private fun <R> restore(args: JsonObject, result: KSerializer<R>): DataResult<R> {
        problem?.let { return DataResult.Failure(it) }
        val isNewest = args.getValue("expected_version").jsonPrimitive.double.toInt() == version
        val outcome = if (restoreStatus == "saved" && !isNewest) "conflict" else restoreStatus
        if (outcome == "saved") {
            version += 1
            body = earlierBody
            fields = earlierFields
        }
        val answer = JsonObject(
            mapOf(
                "status" to JsonPrimitive(outcome),
                "version" to JsonPrimitive(version),
                "body" to JsonPrimitive(body),
                "layout_fields" to fields,
            ),
        )
        return DataResult.Success(DataJson.decodeFromJsonElement(result, answer))
    }

    /** The rules of save_chapter_layout_fields(): the right layout, then the version. */
    private fun <R> saveFields(args: JsonObject, result: KSerializer<R>): DataResult<R> {
        (fieldsProblem ?: problem)?.let { return DataResult.Failure(it) }
        val sent = args.getValue("fields")
        val outcome = when {
            layout != "recipe" && layout != "how_to" -> "wrong_layout"
            args.getValue("expected_version").jsonPrimitive.int != version -> "conflict"
            else -> "saved"
        }
        if (outcome == "saved") {
            sentFields += sent
            fields = sent
            version += 1
        }
        val answer = JsonObject(mapOf("status" to JsonPrimitive(outcome), "version" to JsonPrimitive(version)))
        return DataResult.Success(DataJson.decodeFromJsonElement(result, answer))
    }

    private fun save(text: String, args: JsonObject): JsonObject {
        val isNewest = args.getValue("expected_version").jsonPrimitive.int == version
        val outcome = status ?: if (isNewest) "saved" else "conflict"
        if (outcome == "saved") {
            version += 1
            body = text
            title = args.getValue("title").jsonPrimitive.content
        }
        return JsonObject(mapOf("status" to JsonPrimitive(outcome), "version" to JsonPrimitive(version)))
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
        if (table == "feature_flags") return flags(value, row)
        reads += 1
        problem?.let { return DataResult.Failure(it) }
        val chapter = buildJsonArray {
            addJsonObject {
                put("id", "row4")
                put("code", "ch4")
                put("position", 4)
                put("kind", kind)
                put("layout", layout)
                put("draft_title", title)
                put("draft_body", body)
                put("draft_layout_fields", fields)
                put("draft_version", version)
                putJsonObject("stories") {
                    put("slug", "under-the-lift")
                    put("title", "Under the Lift")
                    put("play_cast", DataJson.parseToJsonElement(cast))
                    putJsonObject("categories") { put("slug", category) }
                    putJsonArray("chapters") {
                        for (position in 1..3) addJsonObject { put("position", position) }
                    }
                }
            }
        }
        return DataResult.Success(DataJson.decodeFromJsonElement(ListSerializer(row), chapter))
    }

    private fun <R> flags(key: String, row: KSerializer<R>): DataResult<List<R>> {
        val flags = buildJsonArray {
            addJsonObject {
                put("key", key)
                put("is_enabled", hasRecipes)
            }
        }
        return DataResult.Success(DataJson.decodeFromJsonElement(ListSerializer(row), flags))
    }
}

/** Someone who is signed in. */
class FakeWriterSession(override var accountKey: String? = "lia") : SessionRepository {
    val state = MutableStateFlow(SignInState.SignedIn)
    override val signInState: Flow<SignInState> = state

    override suspend fun signOut(): DataResult<Unit> = DataResult.Success(Unit)
}
