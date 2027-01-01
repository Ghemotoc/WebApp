/* What really leaves the phone with each request (S1-E16-61, S1-E5-53): a client like the app's, with a pretend network. */
package tech.ghemotoc.data

import io.ktor.client.engine.mock.MockEngine
import io.ktor.client.engine.mock.respond
import io.ktor.http.HttpHeaders
import io.ktor.http.headersOf
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.time.Duration.Companion.hours
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.currentTime
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.JsonElement

@OptIn(kotlinx.coroutines.ExperimentalCoroutinesApi::class)
class RequestHeadersTest {
    /** Each request the client sent. */
    private val network = MockEngine { respond("[]", headers = headersOf(HttpHeaders.ContentType, "application/json")) }
    private val visitor = VisitorAnswers()

    private fun TestScope.headers(token: String?) =
        RequestHeaders(visitor, ReaderCountry({ SignUpConnection(token = token) }, backgroundScope) { currentTime })

    private fun client(headers: RequestHeaders) =
        databaseClient(BackendConfig.of("https://example.supabase.co", "public-key"), headers) { httpEngine = network }

    /** The header [name] of the last request. */
    private fun sent(name: String): String? = network.requestHistory.last().headers[name]

    @Test
    fun aFunctionCallSaysThatAnAppAsksAndFromWhichCountry() = runTest {
        val headers = headers("signed")
        SupabaseDatabaseCalls(client(headers), headers).call("moods", null, JsonElement.serializer())
        assertEquals("yes", sent("X-Client-App"))
        assertEquals("signed", sent("X-Viewer-Country"))
    }

    @Test
    fun aTableReadSaysTheSame() = runTest {
        SupabaseTableReads(client(headers("signed"))).rows("genres", "slug", JsonElement.serializer())
        assertEquals("yes", sent("X-Client-App"))
        assertEquals("signed", sent("X-Viewer-Country"))
    }

    @Test
    fun aCoverSaysTheSame() = runTest {
        SupabaseFileAddresses(client(headers("signed"))).signed("covers", "one.jpg", 1.hours)
        assertEquals("yes", sent("X-Client-App"))
    }

    @Test
    fun withoutACountryAnAppStillSaysThatItIsOne() = runTest {
        SupabaseTableReads(client(headers(token = null))).rows("genres", "slug", JsonElement.serializer())
        assertEquals("yes", sent("X-Client-App"))
        assertNull(sent("X-Viewer-Country"))
    }

    @Test
    fun aVisitorsAnswerGoesWithTheNextCall() = runTest {
        val headers = headers("signed")
        val calls = SupabaseDatabaseCalls(client(headers), headers)
        calls.call("moods", null, JsonElement.serializer())
        assertNull(sent("X-Visitor-Adult"))
        visitor.sayAdult()
        calls.call("moods", null, JsonElement.serializer())
        assertEquals("yes", sent("X-Visitor-Adult"))
    }
}
