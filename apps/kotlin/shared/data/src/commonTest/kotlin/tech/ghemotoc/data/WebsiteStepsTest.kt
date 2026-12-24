/* Starting an age check and emailing a parent through the website's server (S1-E16-21). */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.JsonObject
import tech.ghemotoc.core.api.AgeCheckFailure
import tech.ghemotoc.core.api.ConsentFailure
import tech.ghemotoc.core.api.ConsentRequest

/** Answers every step with [answer] and remembers what was sent. */
private class FakeWebsite(private val answer: DataResult<WebsiteAnswer>) : WebsiteCalls {
    constructor(isSuccess: Boolean, body: String) : this(DataResult.Success(WebsiteAnswer(isSuccess, body)))

    val sent = mutableListOf<Pair<String, String>>()

    override suspend fun post(path: String, body: JsonObject): DataResult<WebsiteAnswer> {
        sent += path to body.toString()
        return answer
    }
}

class WebsiteStepsTest {
    private val request = ConsentRequest("parent@example.com", ConsentRequest.Language.RO)

    /** The website's answer to a started check. */
    private fun startedAt(address: String) = """{"sessionId":"s-1","sdkId":"","checkUrl":"$address"}"""

    private suspend fun startWith(website: WebsiteCalls) = AgeCheckRepository(FakeDatabaseCalls(), website).start()

    private suspend fun askWith(website: WebsiteCalls) = ParentConsentRepository(FakeDatabaseCalls(), website).ask(request)

    @Test
    fun aCheckStartsForTheAppAndOpensAnEncryptedPage() = runTest {
        val website = FakeWebsite(true, startedAt("https://verify.example.com/1"))
        assertEquals(AgeCheckStart.Opens("https://verify.example.com/1"), startWith(website))
        assertEquals(listOf("/api/age-check/start" to """{"from":"app"}"""), website.sent)
    }

    @Test
    fun aPageThatIsNotEncryptedIsNeverOpened() = runTest {
        for (address in listOf("http://verify.example.com/1", "tech.ghemotoc.app://age-check", "")) {
            val answer = startWith(FakeWebsite(true, startedAt(address)))
            assertEquals(AgeCheckStart.Refused(AgeCheckFailure.Error.UNAVAILABLE), answer)
        }
    }

    @Test
    fun theWebsitesReasonIsKept() = runTest {
        val refused = startWith(FakeWebsite(false, """{"error":"not_needed"}"""))
        assertEquals(AgeCheckStart.Refused(AgeCheckFailure.Error.NOT_NEEDED), refused)
    }

    @Test
    fun anErrorPageOrNoConnectionHasAPlainReason() = runTest {
        val errorPage = startWith(FakeWebsite(false, "<html>"))
        assertEquals(AgeCheckStart.Refused(AgeCheckFailure.Error.UNAVAILABLE), errorPage)
        val offline = startWith(FakeWebsite(DataResult.Failure(DataProblem.Offline)))
        assertEquals(AgeCheckStart.Refused(AgeCheckFailure.Error.UNREACHABLE), offline)
        val signedOut = startWith(FakeWebsite(DataResult.Failure(DataProblem.SignedOut)))
        assertEquals(AgeCheckStart.Refused(AgeCheckFailure.Error.SIGNED_OUT), signedOut)
    }

    @Test
    fun theParentsAddressGoesToTheWebsiteOnly() = runTest {
        val website = FakeWebsite(true, "{}")
        assertNull(askWith(website))
        assertEquals("/api/parent-consent/request", website.sent.single().first)
        assertEquals("""{"parentEmail":"parent@example.com","language":"ro"}""", website.sent.single().second)
    }

    @Test
    fun aRefusedEmailSaysWhy() = runTest {
        assertEquals(ConsentFailure.Error.UNAVAILABLE, askWith(FakeWebsite(false, "<html>")))
        assertEquals(ConsentFailure.Error.SIGNED_OUT, askWith(FakeWebsite(DataResult.Failure(DataProblem.SignedOut))))
        assertEquals(ConsentFailure.Error.INVALID, askWith(FakeWebsite(false, """{"error":"invalid"}""")))
    }

    @Test
    fun theDatabasesAnswersAreRead() = runTest {
        val check = """{"outcome":"ok","result":"failed","is_checking":false,"proof":{"can_send":true},"manual_check":{"status":"refused","reason":"Blurred"}}"""
        val age = AgeCheckRepository(FakeDatabaseCalls(check), UnavailableWebsiteCalls).read()
        val read = (age as DataResult.Success).value
        assertEquals("Blurred", read.manualCheck?.reason)
        assertEquals(true, read.proof?.isDeletedWithout, "an answer that doesn't say counts as yes")
        val waiting = """{"outcome":"ok","needs_consent":true,"status":"waiting","parent_email":"parent@example.com"}"""
        val consent = ParentConsentRepository(FakeDatabaseCalls(waiting), UnavailableWebsiteCalls).read()
        assertEquals(ConsentStatus.Waiting, (consent as DataResult.Success).value.status)
    }
}
