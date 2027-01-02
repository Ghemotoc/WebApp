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
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.jsonObject

/** Calls database functions (Postgres RPC) as the signed-in member, under row-level security. */
interface DatabaseCalls {
    /**
     * Calls the database function [name] with [args] (null when it takes none) and reads the
     * answer with [result]. Never throws for a failed call: the failure comes back as a problem.
     */
    suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R>

    /**
     * Gets a new signed country for the calls that follow, five seconds at most (S1-E5-51).
     * @return true when one came, so a chapter that came back empty is worth asking for again.
     */
    suspend fun freshCountry(): Boolean = false
}

/**
 * The JSON settings for every call: unknown fields are skipped, so a new database column
 * doesn't break an older app, and a null optional argument is left out, so the function's
 * own default applies (the generated Args give optional arguments a null default). A null for a
 * field that can't be null reads as that field's default: conversation_with() answers
 * "is_waiting": null before the first message, and one such null must not close a whole page.
 */
val DataJson: Json = Json {
    ignoreUnknownKeys = true
    explicitNulls = false
    encodeDefaults = false
    coerceInputValues = true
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
): DataResult<R> {
    val sent = DataJson.encodeToJsonElement(argsSerializer, args).jsonObject
    return call(name, JsonObject(sent.mapValues { (_, value) -> value.withWholeNumbers() }), result)
}

/** The largest whole number a Double holds exactly (2 to the power of 53). */
private const val LARGEST_EXACT_WHOLE = 9_007_199_254_740_992.0

/**
 * Writes 20.0 as 20, everywhere in this JSON. The generated Args hold every number as a Double
 * (the database types can't tell whole numbers apart), and Postgres refuses "20.0" for an integer.
 */
internal fun JsonElement.withWholeNumbers(): JsonElement =
    when (this) {
        is JsonObject -> JsonObject(mapValues { (_, value) -> value.withWholeNumbers() })
        is JsonArray -> JsonArray(map { it.withWholeNumbers() })
        is JsonPrimitive -> wholeNumberOrSame()
    }

/** This value as a whole number when it is one; text, true, null and fractions stay as they are. */
private fun JsonPrimitive.wholeNumberOrSame(): JsonPrimitive {
    val number = if (isString) null else content.toDoubleOrNull()
    val isWhole = number != null && number % 1.0 == 0.0 && number in -LARGEST_EXACT_WHOLE..LARGEST_EXACT_WHOLE
    return if (number != null && isWhole) JsonPrimitive(number.toLong()) else this
}
