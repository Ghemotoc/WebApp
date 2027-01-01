/* What Home reads for a member and for a visitor, and which chapter Continue opens (APPS-HUB-1). */
package tech.ghemotoc.android.home

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertNotEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.runBlocking
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.ui.home.ContinueTarget
import tech.ghemotoc.ui.home.HomeContent
import tech.ghemotoc.ui.home.HomeRepository
import tech.ghemotoc.ui.home.HomeShelves
import tech.ghemotoc.ui.home.MemberHintAnswer
import tech.ghemotoc.ui.home.MemberHintsAnswer
import tech.ghemotoc.ui.home.ReadingPlaceAnswer
import tech.ghemotoc.ui.home.areHomeTipsDue
import tech.ghemotoc.ui.home.continueTarget

class HomeRepositoryTest {
    @Test
    fun `a member sees their unfinished story and the followed writers, without trending`() {
        val database = memberDatabase()
        val home = memberHome(database)
        assertEquals("salt", home.continueReading?.story?.slug)
        assertEquals(listOf("salt", "poppy"), home.newChapters.map { it.slug })
        assertNull(home.shelves)
        assertNull(database.languages["following"], "followed writers show in every language")
    }

    @Test
    fun `a member who follows nobody and reads nothing sees trending and completed stories`() {
        val database = memberDatabase()
        database.answers["my_discover_cards"] = """{"continue_reading":null,"draft":null,"may_write":true}"""
        database.answers["following"] = listJson()
        val home = memberHome(database)
        assertNull(home.continueReading)
        assertEquals("ferry", home.shelves?.trending?.stories?.first()?.slug)
        assertTrue("ward" in home.shelves?.completed?.stories.orEmpty().map { it.slug })
        assertEquals("ro,en", database.languages["trending"])
    }

    @Test
    fun `trending stories come in the languages the member picked`() {
        val database = memberDatabase()
        database.answers["following"] = listJson()
        database.answers["my_reading_languages"] = """["sv","en"]"""
        memberHome(database)
        assertEquals("sv,en", database.languages["trending"])
    }

    @Test
    fun `a shelf with fewer than five stories asks again in every language`() {
        val database = memberDatabase()
        database.answers["trending"] = listJson("ferry", "f2", "f3", "f4")
        val answer = runBlocking { HomeRepository(database).visitorHome("sv") }
        val home = assertIs<HomeContent.Visitor>(assertIs<DataResult.Success<HomeContent>>(answer).value)
        assertEquals(2, database.asked.count { it == "trending" })
        assertNull(database.languages["trending"], "the second time in every language")
        assertEquals(1, database.asked.count { it == "completed" })
        assertTrue(home.shelves.trending.isTooSmall, "four in every language: no shelf")
        assertFalse(home.shelves.completed.isTooSmall)
    }

    @Test
    fun `Completed is mixed anew each time the app opens, and Trending keeps its order`() {
        val books = Array(12) { "book-$it" }
        val database = memberDatabase()
        database.answers["trending"] = listJson(*books)
        database.answers["completed"] = listJson(*books)
        val first = visitorShelves(HomeRepository(database, mix = 1))
        assertEquals(books.toList(), first.trending.stories.map { it.slug })
        val mixed = first.completed.stories.map { it.slug }
        assertEquals(books.toSet(), mixed.toSet(), "the same books, none lost")
        assertNotEquals(books.toList(), mixed)
        assertNotEquals(mixed, visitorShelves(HomeRepository(database, mix = 2)).completed.stories.map { it.slug })
        // Read again, such as after signing in, the covers stay where they were.
        assertEquals(mixed, visitorShelves(HomeRepository(database, mix = 1)).completed.stories.map { it.slug })
    }

    @Test
    fun `Completed filled up with other languages keeps the reader's own in front`() {
        val database = memberDatabase()
        // Four are too few for a shelf, so it asks for every language.
        database.answers["completed"] = listJson("own", "b", "c", "d")
        val shelves = visitorShelves(HomeRepository(database, mix = 1))
        assertEquals(listOf("own", "b", "c", "d"), shelves.completed.stories.map { it.slug })
    }

    @Test
    fun `one failed list is a problem, not a page with a part missing`() {
        for (failing in listOf("my_discover_cards", "following")) {
            val database = memberDatabase()
            database.problems[failing] = DataProblem.Offline
            val answer = runBlocking { HomeRepository(database).memberHome("en") }
            assertEquals(DataResult.Failure(DataProblem.Offline), answer)
        }
    }

    @Test
    fun `a visitor sees a passage, trending and completed stories in the app's language only`() {
        val database = memberDatabase()
        val answer = runBlocking { HomeRepository(database).visitorHome("ro") }
        val home = assertIs<HomeContent.Visitor>(assertIs<DataResult.Success<HomeContent>>(answer).value)
        assertEquals("ferry", home.shelves.trending.stories.first().slug)
        assertTrue("ward" in home.shelves.completed.stories.map { it.slug })
        assertEquals(setOf("landing_passage", "trending", "completed"), database.asked.toSet())
        assertEquals("ro", database.languages["trending"])
    }

    @Test
    fun `Home without a passage or without the tips is still whole`() {
        val database = memberDatabase()
        database.problems["landing_passage"] = DataProblem.ServerError
        database.problems["my_member_hints"] = DataProblem.ServerError
        val visitor = runBlocking { HomeRepository(database).visitorHome("en") }
        assertNull(assertIs<HomeContent.Visitor>(assertIs<DataResult.Success<HomeContent>>(visitor).value).passage)
        assertFalse(memberHome(database).hasTips)
    }

    @Test
    fun `a new member sees the tips until day 14 or until they hide them`() {
        val joined = MemberHintsAnswer(isShown = true, joinedOn = "2026-12-20", today = "2026-12-20")
        assertTrue(areHomeTipsDue(joined))
        assertTrue(areHomeTipsDue(joined.copy(today = "2027-01-02")))
        assertFalse(areHomeTipsDue(joined.copy(today = "2027-01-03")), "day 15")
        assertFalse(areHomeTipsDue(joined.copy(isShown = false)), "switched off")
        assertFalse(areHomeTipsDue(joined.copy(hints = listOf(MemberHintAnswer("home_tips", isClosed = true)))), "hidden")
        assertFalse(areHomeTipsDue(joined.copy(joinedOn = null)), "no day of joining")
    }

    @Test
    fun `Home suggests stories from a finished one, and is whole without them`() {
        val database = memberDatabase()
        assertNull(memberHome(database).becauseYouRead)
        database.answers["because_you_read"] = """{"source":${storyJson("eyre")},"stories":[${storyJson("moor")}]}"""
        val row = memberHome(database).becauseYouRead
        assertEquals("eyre", row?.source?.slug)
        assertEquals(listOf("moor"), row?.stories?.map { it.slug })
        database.problems["because_you_read"] = DataProblem.Offline
        assertNull(memberHome(database).becauseYouRead)
    }

    @Test
    fun `a list never holds more than 20 stories`() {
        val database = memberDatabase()
        database.answers["following"] = listJson(*Array(21) { "story-$it" })
        assertEquals(20, memberHome(database).newChapters.size)
    }

    @Test
    fun `continue opens the next chapter once this one is read`() {
        val read = ReadingPlaceAnswer(
            chapterCode = "c-14", percent = 97.0, kindNumber = 14, nextCode = "c-15", nextKind = "epilogue",
        )
        assertEquals(ContinueTarget("c-15", "epilogue", null, null), continueTarget(read))
        // Half read, or read with nothing after it: the same chapter.
        assertEquals("c-14", continueTarget(read.copy(percent = 50.0)).chapterCode)
        assertEquals("c-14", continueTarget(read.copy(nextCode = null)).chapterCode)
    }

    @Test
    fun `a chapter only just opened shows no percentage`() {
        assertNull(continueTarget(ReadingPlaceAnswer(chapterCode = "c-1", percent = 0.4)).percentRead)
        assertEquals(60, continueTarget(ReadingPlaceAnswer(chapterCode = "c-1", percent = 60.9)).percentRead)
    }

    /** A visitor's two shelves. */
    private fun visitorShelves(repository: HomeRepository): HomeShelves {
        val answer = runBlocking { repository.visitorHome("en") }
        return assertIs<HomeContent.Visitor>(assertIs<DataResult.Success<HomeContent>>(answer).value).shelves
    }

    /** Reads a member's Home in Romanian. */
    private fun memberHome(database: FakeHomeDatabase): HomeContent.Member {
        val answer = runBlocking { HomeRepository(database).memberHome("ro") }
        return assertIs<HomeContent.Member>(assertIs<DataResult.Success<HomeContent>>(answer).value)
    }
}
