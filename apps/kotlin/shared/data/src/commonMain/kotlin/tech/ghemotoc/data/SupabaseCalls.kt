/*
 * The supabase-kt side of the data layer (APPS-3): database calls and the error mapping.
 * Who calls it: GhemotocBackend builds SupabaseDatabaseCalls; SupabaseSessionRepository uses
 * runCatchingData() too.
 * What it calls next: Postgrest.rpc() over Ktor, with the member's own session token.
 *
 * Nothing here logs a request, an answer or an address (CLAUDE.md rule 12).
 */
package tech.ghemotoc.data

import io.github.jan.supabase.SupabaseClient
import io.github.jan.supabase.annotations.SupabaseExperimental
import io.github.jan.supabase.exceptions.HttpRequestException
import io.github.jan.supabase.exceptions.RestException
import io.github.jan.supabase.postgrest.exception.PostgrestRestException
import io.github.jan.supabase.postgrest.postgrest
import io.github.jan.supabase.postgrest.query.request.RpcRequestBuilder
import kotlinx.coroutines.CancellationException
import kotlinx.serialization.KSerializer
import kotlinx.serialization.SerializationException
import kotlinx.serialization.json.JsonObject

/** [DatabaseCalls] through the Supabase client. @param visitor the answers sent with each call. */
internal class SupabaseDatabaseCalls(
    private val client: SupabaseClient,
    private val visitor: VisitorAnswers,
) : DatabaseCalls {
    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> =
        runCatchingData {
            // Step 1: call the function; PostgREST runs it as the member, under RLS.
            val answer = if (args == null) {
                client.postgrest.rpc(name) { addAnswers() }
            } else {
                client.postgrest.rpc(name, args) { addAnswers() }
            }
            // Step 2: read the answer with the generated serializer.
            readAnswer(result, answer.data)
        }

    /**
     * Sends what a visitor answered on an age question, read afresh for each call. supabase-kt marks
     * a request's own headers as experimental, so an upgrade of it must look at this function.
     */
    @OptIn(SupabaseExperimental::class)
    private fun RpcRequestBuilder.addAnswers() {
        visitor.headers().forEach { (name, answer) -> headers[name] = answer }
    }
}

/**
 * Reads the database's [text] with [result]. A function that returns nothing answers with no text
 * at all, which reads as an empty object: that is how Unit is written.
 */
internal fun <R> readAnswer(result: KSerializer<R>, text: String): R =
    DataJson.decodeFromString(result, text.ifBlank { "{}" })

/**
 * Runs [block] and turns any failure into a [DataResult.Failure] with a plain problem.
 * A cancelled coroutine (the member left the screen) is passed on, never turned into a problem.
 */
internal suspend fun <T> runCatchingData(block: suspend () -> T): DataResult<T> =
    try {
        DataResult.Success(block())
    } catch (cancelled: CancellationException) {
        throw cancelled
    } catch (failure: Throwable) {
        DataResult.Failure(problemForThrowable(failure), hintFrom(failure))
    }

/**
 * The hint our own functions raise with a refusal, or null. Only the hint of a refusal or a limit is ours: Postgres
 * and PostgREST write advice for developers in the same field of other errors.
 */
internal fun hintFrom(failure: Throwable): String? =
    if (failure is PostgrestRestException) hintFor(problemForThrowable(failure), failure.hint) else null

/** The [hint] when it came with a [problem] our own functions explain, or null. */
internal fun hintFor(problem: DataProblem, hint: String?): String? =
    hint?.takeIf { problem in problemsWithHints && it.isNotBlank() }

/**
 * The problems a function of ours explains with a hint: a broken rule, an account that may not, or
 * a limit, which says how long to wait.
 */
private val problemsWithHints = setOf(DataProblem.Refused, DataProblem.NotAllowed, DataProblem.TooMany)

/** The problem for something supabase-kt or the JSON reader threw. */
internal fun problemForThrowable(failure: Throwable): DataProblem =
    when (failure) {
        // The database answered with an error: its code is the most precise.
        is PostgrestRestException -> problemFor(failure.statusCode, failure.code)
        // Auth or another Supabase service answered with an error status.
        is RestException -> problemFor(failure.statusCode)
        // The request never got an answer: no connection, or it timed out.
        is HttpRequestException -> DataProblem.Offline
        // The answer didn't match the generated type: the app is older than the database.
        is SerializationException -> DataProblem.Unknown
        else -> DataProblem.Unknown
    }
