/*
 * How the Story Atlas functions answer: {"outcome": "ok", …} or the reason they did nothing
 * (S1-E16-28).
 * Who calls it: AtlasRepository, StoryWorldRepository and SeriesRepository.
 * What it calls next: DatabaseCalls.
 */
package tech.ghemotoc.data

import kotlinx.serialization.KSerializer
import kotlinx.serialization.SerializationException
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonPrimitive

/** The reason, in the words of the Atlas functions. */
private const val OK = "ok"
private const val NOT_FOUND = "not_found"
private const val NOT_ACTIVE = "not_active"

/** Calls [name] and reads the answer with [answer] once its outcome is "ok". */
internal suspend fun <A, R> DatabaseCalls.ask(
    name: String,
    args: A,
    argsSerializer: KSerializer<A>,
    answer: KSerializer<R>,
): DataResult<R> = when (val said = call(name, args, argsSerializer, JsonElement.serializer())) {
    is DataResult.Failure -> said
    is DataResult.Success -> readOutcome(said.value, answer)
}

/** Calls [name] for a change whose answer holds nothing the page needs. */
internal suspend fun <A> DatabaseCalls.change(name: String, args: A, argsSerializer: KSerializer<A>): DataResult<Unit> =
    ask(name, args, argsSerializer, JsonElement.serializer()).map { }

/** Calls [name], which makes something, and gives its ID. */
internal suspend fun <A> DatabaseCalls.make(name: String, args: A, argsSerializer: KSerializer<A>): DataResult<String> =
    ask(name, args, argsSerializer, JsonObject.serializer()).map { it.getValue("id").jsonPrimitive.content }

/** The answer itself, or what its outcome means. */
private fun <R> readOutcome(said: JsonElement, answer: KSerializer<R>): DataResult<R> {
    val outcome = (said as? JsonObject)?.get("outcome")?.jsonPrimitive?.content
    return when (outcome) {
        OK -> readAnswer(said, answer)
        NOT_FOUND -> DataResult.Failure(DataProblem.NotFound)
        NOT_ACTIVE -> DataResult.Failure(DataProblem.NotAllowed)
        // Such as "not_empty": the page that asked knows what it means.
        else -> DataResult.Failure(DataProblem.Unknown, hint = outcome)
    }
}

/** An answer in a shape this app can't read is a fault of ours, never a crash. */
private fun <R> readAnswer(said: JsonElement, answer: KSerializer<R>): DataResult<R> = try {
    DataResult.Success(DataJson.decodeFromJsonElement(answer, said))
} catch (_: SerializationException) {
    DataResult.Failure(DataProblem.ServerError)
}
