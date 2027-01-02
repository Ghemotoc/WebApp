/* The notice staff put over every page (S1-E16-101). */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.time.Duration.Companion.minutes
import kotlin.time.TestTimeSource
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.jsonPrimitive

class SiteNoticesTest {
    private val clock = TestTimeSource()

    private fun row(key: String, day: String, showOn: String = "all", audience: String? = null, kind: String = "important", text: String = "Repairs") =
        """{"market_code":"ro","entry_key":"$key","language_code":"en","show_from":"$day","content":{"texts":{"en":"$text"},
            "link":"/help","noticeType":"$kind","showOn":"$showOn"${audience?.let { ""","audience":"$it"""" }.orEmpty()}}}"""

    private fun noticesFrom(calls: DatabaseCalls) = SiteNotices(calls, { SignUpConnection(country = "SE") }, clock)

    private suspend fun liveFrom(vararg rows: String): List<SiteNotice> =
        noticesFrom(FakeDatabaseCalls(rows.joinToString(",", "[", "]"))).also { it.refresh("en") }.live.value

    @Test
    fun theNewestNoticeIsShownAndAClosedOneIsNotReplacedByAnOlderOne() = runTest {
        val live = liveFrom(row("old", "2027-01-01T00:00:00Z"), row("new", "2027-01-02T00:00:00Z"))
        val shown = noticeForPage(live, emptySet(), isHome = false, isMember = false)
        assertEquals("ro:new:2027-01-02T00:00:00Z", shown?.key)
        assertNull(noticeForPage(live, setOf(shown!!.key), isHome = false, isMember = false))
    }

    @Test
    fun aNoticeForHomeStaysOnHomeAndOneForMembersIsHiddenFromVisitors() = runTest {
        val home = liveFrom(row("home", "2027-01-01T00:00:00Z", showOn = "home"))
        assertNull(noticeForPage(home, emptySet(), isHome = false, isMember = true))
        assertEquals("Repairs", noticeForPage(home, emptySet(), isHome = true, isMember = false)?.text)
        val members = liveFrom(row("members", "2027-01-01T00:00:00Z", audience = "members"))
        assertNull(noticeForPage(members, emptySet(), isHome = true, isMember = false))
        assertEquals("Repairs", noticeForPage(members, emptySet(), isHome = true, isMember = true)?.text)
    }

    @Test
    fun aNoticeWithoutWordsOrOfAnUnknownKindIsLeftOut() = runTest {
        val live = liveFrom(
            row("empty", "2027-01-01T00:00:00Z", text = " "),
            row("unknown", "2027-01-01T00:00:00Z", kind = "party"),
            """{"entry_key":"broken","content":{}}""",
            row("news", "2027-01-01T00:00:00Z", kind = "news"),
        )
        assertEquals(listOf(NoticeKind.News), live.map { it.kind })
        assertEquals("/help", live.single().link)
    }

    @Test
    fun theAnswerIsAskedForAgainAfterFiveMinutesAndInAnotherLanguage() = runTest {
        val calls = FakeDatabaseCalls("[]")
        val notices = noticesFrom(calls)
        notices.refresh("en")
        notices.refresh("en")
        assertEquals(1, calls.names.size)
        notices.refresh("ro")
        assertEquals(2, calls.names.size)
        clock += 5.minutes
        notices.refresh("ro")
        assertEquals(3, calls.names.size)
        val sent = calls.sentArgs.last()
        assertEquals(listOf("SE", "notice", "ro"), listOf("visitor_country", "wanted_kind", "wanted_language").map { sent?.get(it)?.jsonPrimitive?.content })
    }

    @Test
    fun aFailedAnswerIsAskedForAgainOnTheNextPage() = runTest {
        val calls = FakeDatabaseCalls(problem = DataProblem.Offline)
        val notices = noticesFrom(calls)
        notices.refresh("en")
        notices.refresh("en")
        assertEquals(2, calls.names.size)
    }

    @Test
    fun aClosedNoticeStaysClosedUntilItIsPublishedAgain() = runTest {
        val notices = noticesFrom(FakeDatabaseCalls("[${row("down", "2027-01-01T00:00:00Z")}]"))
        notices.refresh("en")
        val notice = notices.live.value.single()
        notices.close(notice)
        assertNull(noticeForPage(notices.live.value, notices.closed.value, isHome = true, isMember = false))
        val again = notice.copy(key = "ro:down:2027-01-03T00:00:00Z")
        assertEquals(again, noticeForPage(listOf(again), notices.closed.value, isHome = true, isMember = false))
    }
}
