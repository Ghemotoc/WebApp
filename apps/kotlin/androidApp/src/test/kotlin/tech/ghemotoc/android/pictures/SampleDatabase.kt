/*
 * The database behind the pictures of the screens (APPS-SHOTS-1): it answers from files recorded
 * from a local database with sample stories, so the pictures need no network.
 * Who calls it: ScreenPicturesTest. How to record new answers: src/test/pictures/README.md.
 * What it calls next: LocalDatabase, only while recording.
 */
package tech.ghemotoc.android.pictures

import java.io.File
import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.core.database.NoteActiveMinuteRpc
import tech.ghemotoc.core.database.SaveReadingPositionRpc
import tech.ghemotoc.core.database.StoryHasCopiedWorkNoteRpc
import tech.ghemotoc.core.database.WebsiteContentRpc
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.TableReads

/** The folder with the answers, one file for each person. */
private const val ANSWERS_FOLDER = "src/test/pictures/answers"

/**
 * Recorded answers for one person.
 *
 * @property person the file's name: "visitor", or the seed persona who is signed in.
 * @property live the local database while recording, else null.
 * @param instead answers by hand that win over the file's, as JSON by question ("my_age_check {}").
 */
class SampleDatabase(
    private val person: String,
    private val live: LocalDatabase?,
    instead: Map<String, String> = emptyMap(),
) : DatabaseCalls, TableReads {
    private val file = File(ANSWERS_FOLDER, "$person.json")
    private val answers: MutableMap<String, JsonElement> =
        readAnswers().apply { putAll(instead.mapValues { DataJson.parseToJsonElement(it.value) }) }

    /** What a screen asked for that no file answers: the test says so by name. */
    val missing = mutableSetOf<String>()

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        // The place in a chapter changes with every pixel of the page, and nothing on screen shows the answer.
        if (name == SaveReadingPositionRpc.NAME) return DataResult.Failure(DataProblem.Offline)
        // Sent from every screen, and nothing on screen shows the answer (S1-E16-95).
        if (name == NoteActiveMinuteRpc.NAME) return DataResult.Failure(DataProblem.Offline)
        // Asked for every member's story; only the picture of the note itself has one (S1-E16-119).
        if (name == StoryHasCopiedWorkNoteRpc.NAME && "$name $args" !in answers) return DataResult.Failure(DataProblem.Offline)
        // Asked on every page; only the pictures of the notice itself have one (S1-E16-101).
        if (isAboutNotices(name, args) && NOTICES !in answers) return DataResult.Failure(DataProblem.Offline)
        if (isAboutNotices(name, args)) return answer(NOTICES, result) { null }
        // A picture of a refusal names the function that says no.
        if (REFUSES + name in answers) return DataResult.Failure(DataProblem.NotAllowed)
        return answer("$name ${args ?: "{}"}", result) { it.callFunction(name, args) }
    }

    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> =
        answer("$table?$columns", kotlinx.serialization.builtins.ListSerializer(row)) { it.readTable(table, columns) }

    override suspend fun <R> rowsWhere(
        table: String,
        columns: String,
        column: String,
        value: String,
        row: KSerializer<R>,
    ): DataResult<List<R>> =
        answer("$table?$columns&$column=$value", kotlinx.serialization.builtins.ListSerializer(row)) {
            it.readTable(table, columns, "&$column=eq.$value")
        }

    private fun isAboutNotices(name: String, args: JsonObject?): Boolean =
        name == WebsiteContentRpc.NAME && args?.get("wanted_kind")?.jsonPrimitive?.content == "notice"

    /** Writes what was recorded, sorted, so a new recording shows only real changes. */
    fun save() {
        if (live == null) return
        file.parentFile.mkdirs()
        file.writeText(PrettyJson.encodeToString(JsonObject.serializer(), JsonObject(answers.toSortedMap())) + "\n")
    }

    /** The recorded answer to [question], asked again while recording. */
    private fun <R> answer(question: String, result: KSerializer<R>, ask: (LocalDatabase) -> JsonElement?): DataResult<R> {
        // Step 1: while recording, ask the local database and keep what it says.
        live?.let(ask)?.let { answers[question] = if (question.startsWith(SETTINGS_QUESTION)) settingsTheAppReads(it) else it }
        // Step 2: read the kept answer; a question nobody recorded is a failed call.
        val answer = answers[question]
        if (answer == null) {
            missing.add(question)
            return DataResult.Failure(DataProblem.ServerError)
        }
        return DataResult.Success(read(if (question.startsWith(FLAGS_QUESTION)) withCompanyButtons(answer) else answer, result))
    }

    /** The local database keeps Google and Apple off for the older tests; the pictures show both. */
    private fun withCompanyButtons(flags: JsonElement): JsonElement =
        JsonArray(
            flags.jsonArray.map { row ->
                val isCompany = row.jsonObject["key"]?.jsonPrimitive?.content in COMPANY_FLAGS
                if (isCompany) JsonObject(row.jsonObject + ("is_enabled" to JsonPrimitive(true))) else row
            },
        )

    /** Reads [answer]; a function that answers nothing is read as Unit. */
    @Suppress("UNCHECKED_CAST")
    private fun <R> read(answer: JsonElement, result: KSerializer<R>): R =
        if (result.descriptor == UNIT_DESCRIPTOR) Unit as R else DataJson.decodeFromJsonElement(result, answer)

    private fun readAnswers(): MutableMap<String, JsonElement> =
        if (file.exists()) DataJson.decodeFromString(JsonObject.serializer(), file.readText()).toMutableMap() else mutableMapOf()

    /** The settings table holds every setting of the website too; only what the app looks up is kept. */
    private fun settingsTheAppReads(rows: JsonElement): JsonElement =
        JsonArray(rows.jsonArray.filter { it.jsonObject["key"]?.jsonPrimitive?.content in SETTINGS_THE_APP_READS })

    companion object {
        /** Before a function's name in the answers of one picture: that function says no. */
        const val REFUSES = "refuses "

        /** The key of the live notices in the answers of one picture, in any language. */
        const val NOTICES = "live notices"
        private const val SETTINGS_QUESTION = "settings?"
        private const val FLAGS_QUESTION = "feature_flags?"

        /** Read by SignInCompaniesRepository. */
        private val COMPANY_FLAGS = setOf("social_login", "social_login_google", "social_login_apple")

        /** Looked up by MyProfileRepository and JoinRulesRepository. */
        private val SETTINGS_THE_APP_READS = setOf("handle_change_days", "pen_name_change_days", "age_check_countries")
        private val UNIT_DESCRIPTOR = kotlinx.serialization.serializer<Unit>().descriptor
        private val PrettyJson = kotlinx.serialization.json.Json { prettyPrint = true }
    }
}
