/*
 * A stand-in for reading tables, and one for the website's server, in the data layer's tests (S1-E16-22).
 * Who calls it: HelpAndLegalTest and LoginSettingsTest.
 */
package tech.ghemotoc.data

import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.json.JsonObject

/** Answers with the rows prepared for each table, as JSON; a table without any can't be reached. */
class PreparedTables(private val rowsByTable: Map<String, String>) : TableReads {
    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> {
        val text = rowsByTable[table] ?: return DataResult.Failure(DataProblem.Offline)
        return DataResult.Success(DataJson.decodeFromString(ListSerializer(row), text))
    }

    override suspend fun <R> rowsWhere(
        table: String,
        columns: String,
        column: String,
        value: String,
        row: KSerializer<R>,
    ): DataResult<List<R>> = rows(table, columns, row)
}

/** Answers every step with the same answer and keeps what was sent. */
class PreparedWebsite(private val isSuccess: Boolean, private val body: String) : WebsiteCalls {
    /** The last thing sent. */
    var sent: JsonObject? = null

    override suspend fun post(path: String, body: JsonObject): DataResult<WebsiteAnswer> {
        sent = body
        return DataResult.Success(WebsiteAnswer(isSuccess, this.body))
    }
}
