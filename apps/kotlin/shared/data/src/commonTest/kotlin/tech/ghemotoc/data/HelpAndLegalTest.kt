/* Help, legal pages, support requests and bug reports (S1-E16-22). */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.core.database.SupportTicketCategory
import tech.ghemotoc.core.database.SupportTicketStatus

class HelpAndLegalTest {
    private fun versionRow(version: String, language: String, day: String, slug: String = "terms") =
        """{"version_label":"$version","language":"$language","title":"Terms","body_markdown":"$version $language",
            "published_at":"$day","legal_documents":{"slug":"$slug"}}"""

    @Test
    fun theNewestLiveVersionIsShownInTheReadersLanguage() = runTest {
        val old = versionRow("1.0", "ro", "2026-11-01T00:00:00Z")
        val rows = "[$old,${versionRow("1.1", "en", "2026-12-01T00:00:00Z")},${versionRow("1.1", "ro", "2026-12-01T00:00:00Z")}]"
        val legal = LegalRepository(PreparedTables(mapOf("legal_document_versions" to rows)))
        val document = assertIs<DataResult.Success<List<LegalVersion>>>(legal.document("terms")).value
        assertEquals("1.1 ro", liveVersion(document, "ro")?.body)
        // A language without a translation reads the English text.
        assertEquals("1.1 en", liveVersion(document, "sv")?.body)
        val list = assertIs<DataResult.Success<List<LegalVersion>>>(legal.documents("ro")).value
        assertEquals(listOf("1.1"), list.map { it.version })
    }

    @Test
    fun aDocumentWithoutALiveVersionIsNotFound() = runTest {
        val legal = LegalRepository(PreparedTables(mapOf("legal_document_versions" to "[]")))
        assertEquals(DataProblem.NotFound, assertIs<DataResult.Failure>(legal.document("terms")).problem)
    }

    @Test
    fun helpLeavesOutLegalTextsAndKeepsWhatItRead() = runTest {
        val content = """{"title":"Covers","section":"Writing","body":"Pick.","question":"Why?","answer":"Because."}"""
        val rows = """[{"entry_key":"covers","language_code":"en","content":$content},
            {"entry_key":"legal-ro-contest","language_code":"en","content":$content},{"entry_key":"broken","content":{}}]"""
        val calls = FakeDatabaseCalls(rows)
        val help = HelpRepository(calls) { SignUpConnection() }
        val read = assertIs<DataResult.Success<HelpContent>>(help.read("ro")).value
        assertEquals(listOf("covers"), read.pages.map { it.key })
        assertEquals("en", read.pages.single().language)
        assertEquals(setOf("Writing"), read.topics.keys)
        help.read("ro")
        assertEquals(2, calls.names.size)
        help.read("ro", isFresh = true)
        assertEquals(4, calls.names.size)
    }

    @Test
    fun aRequestIsAnsweredOnlyWhileItIsOpen() = runTest {
        fun row(number: Int, status: String) =
            """{"number":$number,"status":"$status","subject":"Cover","team_replied_last":true,"last_message_at":null}"""
        val support = SupportRepository(FakeDatabaseCalls("[${row(7, "pending_on_user")},${row(6, "solved")}]"))
        val requests = assertIs<DataResult.Success<List<SupportRequestLine>>>(support.requests()).value
        assertEquals(listOf(true, false), requests.map { it.isAnswered })
        assertEquals(listOf(7, 6), requests.map { it.number })
    }

    @Test
    fun aClosedOrJoinedRequestTakesNoAnswer() {
        val open = SupportThread(7, "Cover", SupportTicketStatus.SOLVED)
        assertTrue(open.takesAnswers)
        assertFalse(open.copy(status = SupportTicketStatus.CLOSED).takesAnswers)
        assertFalse(open.copy(mergedInto = 6).takesAnswers)
    }

    @Test
    fun someoneElsesRequestIsNotFound() = runTest {
        val answer = SupportRepository(FakeDatabaseCalls("null")).request(7)
        assertEquals(DataProblem.NotFound, assertIs<DataResult.Failure>(answer).problem)
    }

    @Test
    fun aNewRequestGivesItsNumber() = runTest {
        val calls = FakeDatabaseCalls("""{"number":1043}""")
        val answer = SupportRepository(calls).ask(SupportTicketCategory.BUG, " Cover ", "It is cut off.\n")
        assertEquals(DataResult.Success(1043), answer)
        assertEquals("Cover", calls.sentArgs.single()?.get("subject")?.jsonPrimitive?.content)
    }

    @Test
    fun theWaitIsReadFromTheHint() {
        assertEquals(12, waitMinutes("wait_minutes:12"))
        assertNull(waitMinutes("something else"))
        assertNull(waitMinutes(null))
    }

    private fun reports(website: WebsiteCalls) = BugReportRepository(
        website,
        FakeAuthCalls(email = "lia.writes@example.com"),
        PreparedTables(mapOf("profiles" to """[{"id":"4f0c1c9e-0000-4000-8000-000000000001","handle":"lia_writes"}]""")),
    )

    @Test
    fun aBugReportSaysNothingAboutThePhoneWhenTheSwitchIsOff() = runTest {
        val website = PreparedWebsite(isSuccess = true, """{"reference":"#1044","acknowledged":true}""")
        assertEquals(DataResult.Success("#1044"), reports(website).send("The list jumps.", device = null, "en"))
        val context = website.sent?.get("pageContext")?.jsonObject
        assertEquals("not shared", context?.get("browser")?.jsonPrimitive?.content)
        assertEquals("not shared", context?.get("screenSize")?.jsonPrimitive?.content)
    }

    @Test
    fun tooManyBugReportsAreSaidAsSuch() = runTest {
        val limited = PreparedWebsite(isSuccess = false, """{"error":"limited"}""")
        val answer = reports(limited).send("Again.", DeviceDetails("Pixel 9", "412 x 915"), "ro")
        assertEquals(DataProblem.TooMany, assertIs<DataResult.Failure>(answer).problem)
    }
}
