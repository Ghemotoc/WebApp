/*
 * What the website answers about a few words, for the pictures of the word card (S1-E4-18b).
 * Who calls it: takePicture(), for every screen. The meanings are Open English WordNet's (CC BY 4.0).
 * What it calls next: nothing.
 */
package tech.ghemotoc.android.pictures

import kotlinx.coroutines.awaitCancellation
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.WebsiteAnswer
import tech.ghemotoc.data.WebsiteCalls

private const val STONE =
    """{"word":"stone","groups":[{"kind":"noun","meanings":["a lump or mass of hard consolidated mineral matter",""" +
        """"building material consisting of a piece of rock hewn in a definite shape for a special purpose",""" +
        """"a crystalline rock that can be cut and polished for jewelry"]}]}"""

private const val FADE =
    """{"word":"fade","groups":[{"kind":"verb","meanings":["become less clearly visible or distinguishable","lose freshness, vigor, or vitality"]},""" +
        """{"kind":"noun","meanings":["a gradual ending of a film or a song"]}]}"""

private const val CLOSE =
    """{"word":"close","groups":[{"kind":"verb","meanings":["move so that an opening or passage is obstructed","complete a business deal",""" +
        """"finish a game in baseball by protecting a lead"]}]}"""

private const val EVENING =
    """{"word":"evening","groups":[{"kind":"noun","meanings":["the latter part of the day","a later concluding time period"]}]}"""

private val MEANINGS = mapOf("evening" to EVENING, "stone" to STONE, "faded" to FADE, "closed" to CLOSE)

/** "lamps" never gets an answer and "hymnbook" gets an error; any other word isn't in the list. */
internal object SampleWords : WebsiteCalls {
    override suspend fun post(path: String, body: JsonObject): DataResult<WebsiteAnswer> = DataResult.Failure(DataProblem.ServerError)

    override suspend fun postAsNobody(path: String, body: JsonObject): DataResult<WebsiteAnswer> {
        val word = (body["word"] as JsonPrimitive).content
        if (word == "lamps") awaitCancellation()
        if (word == "hymnbook") return DataResult.Failure(DataProblem.Offline)
        return DataResult.Success(WebsiteAnswer(isSuccess = true, MEANINGS[word] ?: """{"word":null,"groups":[]}"""))
    }
}
