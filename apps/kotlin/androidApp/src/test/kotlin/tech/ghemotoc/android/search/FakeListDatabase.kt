/*
 * A stand-in for the database in the tests of Search and of the lists (APPS-HUB-5).
 * Who calls it: SearchLoaderTest, PagedLoaderTest and BrowseRepositoryTest.
 */
package tech.ghemotoc.android.search

import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.DataProblem

/** One question the app asked. */
class Question(val name: String, private val args: JsonObject?) {
    /** One of the values sent, as text. */
    operator fun get(argument: String): String? = args?.get(argument)?.jsonPrimitive?.contentOrNull

    /** The function, or the list for browse_stories. */
    val about: String get() = this["list_kind"] ?: name
}

/** Answers with whatever [answer] makes of a question; null is a lost connection. */
class FakeListDatabase(var answer: (Question) -> String?) : DatabaseCalls {
    /** The questions, in order. */
    val questions = mutableListOf<Question>()

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        val question = Question(name, args).also(questions::add)
        val json = answer(question) ?: return DataResult.Failure(DataProblem.Offline)
        return DataResult.Success(DataJson.decodeFromString(result, json))
    }
}
