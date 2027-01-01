/*
 * A stand-in for one member's account in the Settings tests (APPS-ME-1): prepared answers, a list
 * of what was sent, and a gate that holds the next call.
 * Who calls it: every test in this folder.
 */
package tech.ghemotoc.android.settings

import kotlinx.coroutines.CompletableDeferred
import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.contentOrNull
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.TableReads

/** The account. @param profile the member's own row, as JSON. */
class FakeAccount(private val profile: String = LIA) : DatabaseCalls, TableReads {
    /** Each call as "name first-argument". */
    val sent = mutableListOf<String>()
    val failures = mutableMapOf<String, DataResult.Failure>()
    val answers = mutableMapOf(
        "my_privacy_settings" to """{"is_under_18":false,"checks_personal_details":true}""",
        "set_my_bio" to "\"ok\"",
        "set_my_handle" to "\"ok\"",
        "set_my_pen_name" to "\"ok\"",
    )

    /** While set, the next call waits for it. */
    var gate: CompletableDeferred<Unit>? = null

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        if (args != null) sent.add("$name ${args.values.first().let { (it as? JsonPrimitive)?.contentOrNull ?: it }}")
        gate?.await()
        failures[name]?.let { return it }
        return DataResult.Success(DataJson.decodeFromString(result, answers[name] ?: "{}"))
    }

    override suspend fun <R> rowsWhere(
        table: String,
        columns: String,
        column: String,
        value: String,
        row: KSerializer<R>,
    ): DataResult<List<R>> = rows(table, columns, row)

    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> {
        val rows = if (table == "profiles") "[$profile]" else "[]"
        return DataResult.Success(DataJson.decodeFromString(ListSerializer(row), rows))
    }

    private companion object {
        const val LIA = """{"handle":"lia_writes","pen_name":"Lia","headline":"Salt and lifts","bio":"Writes."}"""
    }
}
