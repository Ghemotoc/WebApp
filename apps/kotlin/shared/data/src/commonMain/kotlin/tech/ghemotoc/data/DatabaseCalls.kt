/*
 * One way to call a database function from the apps (APPS-3).
 * Who calls it: the repositories (StoryRepository, ReportRepository, BlockRepository and the ones
 * area builders add), always with a generated `…Rpc` object from tech.ghemotoc.core.database.
 * What it calls next: SupabaseDatabaseCalls in the app, or a fake in tests.
 *
 * Repositories depend on this interface, not on supabase-kt (Gamma et al., 1995: depend on
 * interfaces), so their tests run without a network and a future client swap touches one file.
 */
package tech.ghemotoc.data

import kotlinx.serialization.KSerializer
import kotlinx.serialization.SerializationStrategy
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonObject

/** Calls database functions (Postgres RPC) as the signed-in member, under row-level security. */
interface DatabaseCalls {
    /**
     * Calls the database function [name] with [args] (null when it takes none) and reads the
     * answer with [result]. Never throws for a failed call: the failure comes back as a problem.
     */
    suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R>
}

/**
 * The JSON settings for every call: unknown fields are skipped, so a new database column
 * doesn't break an older app, and a null optional argument is left out, so the function's
 * own default applies (the generated Args give optional arguments a null default).
 */
val DataJson: Json = Json {
    ignoreUnknownKeys = true
    explicitNulls = false
    encodeDefaults = false
}

/**
 * Calls [name] with typed [args] (a generated `…Rpc.Args`), written with [argsSerializer].
 * Example: calls.call(SetBlockRpc.NAME, SetBlockRpc.Args(...), SetBlockRpc.Args.serializer(), SetBlockRpc.result)
 */
suspend fun <A, R> DatabaseCalls.call(
    name: String,
    args: A,
    argsSerializer: SerializationStrategy<A>,
    result: KSerializer<R>,
): DataResult<R> = call(name, DataJson.encodeToJsonElement(argsSerializer, args).jsonObject, result)
