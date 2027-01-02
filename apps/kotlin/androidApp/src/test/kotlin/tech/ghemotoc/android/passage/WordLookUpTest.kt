/* The meaning of a selected word: what is asked, and what the card says (S1-E4-18b). */
package tech.ghemotoc.android.passage

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.JsonObject
import tech.ghemotoc.android.home.FakeHomeDatabase
import tech.ghemotoc.android.pictures.FixedSession
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.WebsiteAnswer
import tech.ghemotoc.data.WebsiteCalls
import tech.ghemotoc.ui.words.WordLookUp
import tech.ghemotoc.ui.words.WordState
import tech.ghemotoc.ui.words.oneWordIn
import tech.ghemotoc.ui.words.wordsToLookUp

private const val KETTLE = """{"word":"kettle","groups":[{"kind":"noun","meanings":["a metal pot"]}]}"""

/** The website; it answers when the test says so and keeps what was sent without a sign-in. */
private class Website : WebsiteCalls {
    val sent = mutableListOf<Pair<String, String>>()
    var answer = CompletableDeferred<DataResult<WebsiteAnswer>>()

    override suspend fun post(path: String, body: JsonObject) = error("The reader's sign-in must not go along")

    override suspend fun postAsNobody(path: String, body: JsonObject): DataResult<WebsiteAnswer> {
        sent += path to body.toString()
        return answer.await()
    }
}

@OptIn(ExperimentalCoroutinesApi::class)
class WordLookUpTest {
    private val website = Website()
    private val meanings = GhemotocBackend.forTesting(FixedSession(isSignedIn = true), FakeHomeDatabase(), website = website).wordMeanings

    private fun TestScope.lookUp() = WordLookUp(backgroundScope, meanings, assertNotNull(meanings.listFor("en")))

    @Test
    fun `one word is found without the signs around it`() {
        assertEquals("kettle", oneWordIn("“kettle,”"))
        assertEquals("o'clock", oneWordIn("o'clock."))
        assertEquals("well-known", oneWordIn("well-known"))
        assertNull(oneWordIn("the kettle"))
        assertNull(oneWordIn("…"))
    }

    @Test
    fun `a paragraph's words are listed once each and in their order`() {
        val text = "“The kettle sang,” said o'Neil\u2014the well-known cook… In 1912, the lid fell."
        val words = listOf("The", "kettle", "sang", "said", "o'Neil", "well-known", "cook", "In", "lid", "fell")
        assertEquals(words, wordsToLookUp(text))
    }

    @Test
    fun `only the word and the language are sent, and the card shows the answer`() = runTest {
        website.answer.complete(DataResult.Success(WebsiteAnswer(isSuccess = true, KETTLE)))
        val card = lookUp()
        card.ask("kettles")
        runCurrent()
        assertEquals(listOf("/api/word-meaning" to """{"language":"en","word":"kettles"}"""), website.sent)
        assertEquals("kettle", assertIs<WordState.Found>(card.stateOf("kettles")).meaning.word)
        assertEquals(WordState.JustAsked, card.stateOf("lid"), "An answer about another word showed")
    }

    @Test
    fun `the card says it is looking only after a moment`() = runTest {
        val card = lookUp()
        card.ask("kettle")
        advanceTimeBy(299)
        assertEquals(WordState.JustAsked, card.stateOf("kettle"))
        advanceTimeBy(2)
        assertEquals(WordState.Looking, card.stateOf("kettle"))
    }

    @Test
    fun `an unknown word and no answer are told apart`() = runTest {
        website.answer.complete(DataResult.Success(WebsiteAnswer(isSuccess = true, """{"word":null,"groups":[]}""")))
        val card = lookUp()
        card.ask("ilinca")
        runCurrent()
        assertEquals(WordState.NotFound, card.stateOf("ilinca"))

        website.answer = CompletableDeferred(DataResult.Success(WebsiteAnswer(isSuccess = false, "{}")))
        card.ask("kettle")
        runCurrent()
        assertEquals(WordState.Failed, card.stateOf("kettle"))

        website.answer = CompletableDeferred(DataResult.Failure(DataProblem.Offline))
        card.ask("lid")
        runCurrent()
        assertEquals(WordState.Failed, card.stateOf("lid"))
    }

    @Test
    fun `a story in a language without a word list has no look-up`() {
        assertNull(meanings.listFor("ro"))
        assertNotNull(meanings.listFor("eng"))
    }
}
