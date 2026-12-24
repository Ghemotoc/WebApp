/*
 * Reading rows of a table, where no database function returns them (APPS-3f).
 * Who calls it: JoinRulesRepository, WritingRepository and others. What it calls next: Postgrest over the one Supabase client;
 * row-level security decides which rows come back.
 */
package tech.ghemotoc.data

import io.github.jan.supabase.SupabaseClient
import io.github.jan.supabase.postgrest.postgrest
import io.github.jan.supabase.postgrest.query.Columns
import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.ListSerializer

/** Reads tables. */
interface TableReads {
    /**
     * Every row of [table] this person may read.
     * @param columns the columns to ask for, as PostgREST writes them.
     * @param row reads one row.
     */
    suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>>

    /**
     * The rows of [table] whose [column] holds [value], for reading one thing without the rest.
     * @param columns the columns to ask for, as PostgREST writes them.
     * @param row reads one row.
     */
    suspend fun <R> rowsWhere(
        table: String,
        columns: String,
        column: String,
        value: String,
        row: KSerializer<R>,
    ): DataResult<List<R>>
}

/** [TableReads] through the Supabase client. */
internal class SupabaseTableReads(private val client: SupabaseClient) : TableReads {
    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> =
        runCatchingData {
            val answer = client.postgrest.from(table).select(Columns.raw(columns))
            DataJson.decodeFromString(ListSerializer(row), answer.data)
        }

    override suspend fun <R> rowsWhere(
        table: String,
        columns: String,
        column: String,
        value: String,
        row: KSerializer<R>,
    ): DataResult<List<R>> =
        runCatchingData {
            val answer = client.postgrest.from(table).select(Columns.raw(columns)) { filter { eq(column, value) } }
            DataJson.decodeFromString(ListSerializer(row), answer.data)
        }
}
