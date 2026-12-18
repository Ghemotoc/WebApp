/*
 * A stand-in for the database in the data layer's tests (APPS-3).
 * Who calls it: the repository tests. It records each call and answers with prepared JSON.
 */
package tech.ghemotoc.data

import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonObject

/** Answers every call with [answerJson] (or [problem] when set) and remembers what was asked. */
class FakeDatabaseCalls(
    private val answerJson: String = "null",
    private val problem: DataProblem? = null,
) : DatabaseCalls {
    /** The function names called, in order. */
    val names = mutableListOf<String>()

    /** The arguments sent, in order. */
    val sentArgs = mutableListOf<JsonObject?>()

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        names.add(name)
        sentArgs.add(args)
        if (problem != null) return DataResult.Failure(problem)
        return DataResult.Success(DataJson.decodeFromString(result, answerJson))
    }
}
