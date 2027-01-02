/*
 * Loading a story and doing what the reader asks on its page (APPS-HUB-2).
 * Unconfined runs each call at once, so a test reads the state straight after an action.
 */
package tech.ghemotoc.android.story

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.core.database.LibraryShelf
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.story.GateQuestion
import tech.ghemotoc.ui.story.GateStep
import tech.ghemotoc.ui.story.HistoricalAcceptance
import tech.ghemotoc.ui.story.MissingPart
import tech.ghemotoc.ui.story.StoryNotice
import tech.ghemotoc.ui.story.StoryPageContent
import tech.ghemotoc.ui.story.StoryPageLoader
import tech.ghemotoc.ui.story.StoryPageRepository
import tech.ghemotoc.ui.story.VisitAnswers

/** What makes the sample story a classic. */
private const val CLASSIC = ""","writer":{"display_name":"ghemotoc","handle":"ghemotoc","bio":"","classic_author":{"name":"Victor Hugo"}}"""

/** What the database says about a classic that has a file. */
private const val CLASSIC_FACTS = """{"version":"v1","page_text":"free_source","source_title":"Les Misérables",
    "source_url":"https://en.wikisource.org/wiki/Les_Mis%C3%A9rables","licence_name":null,"licence_url":null,
    "author":{"name":"Victor Hugo","is_collection":false},"is_translation":true,"original_language":"fr",
    "translator_name":"Isabel Hapgood","first_published_year":1862}"""

class StoryPageLoaderTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val signIn = MutableStateFlow(SignInState.SignedIn)
    private val database = FakeStoryDatabase()
    private val visit = VisitAnswers()

    @AfterTest
    fun stop() = scope.cancel()

    private fun open(): StoryPageLoader =
        StoryPageLoader(scope, signIn, StoryPageRepository(database, visit), storySlug = "salt")

    private val StoryPageLoader.shown: StoryPageContent get() = assertNotNull(loader.page)

    @Test
    fun `a member sees the story with their shelf, place and follow`() {
        val page = open().shown
        assertEquals("The Salt Mine Choir", page.story.title)
        assertEquals(LibraryShelf.READING, page.library?.shelf)
        assertEquals("c-2", page.library?.place?.chapterCode)
        assertEquals(3, page.follow?.followerCount)
    }

    @Test
    fun `a visitor's page asks for the story and its series alone`() {
        signIn.value = SignInState.SignedOut
        val page = open().shown
        assertFalse(page.isMember)
        assertNull(page.library)
        assertEquals(listOf("get_story_page", "story_series_line"), database.askedNames)
    }

    @Test
    fun `a visitor and a member can download a classic when the database says so`() {
        database.answers["get_story_page"] = storyPageJson(CLASSIC)
        database.answers["classic_download"] = CLASSIC_FACTS
        assertEquals("v1", open().shown.download?.version)
        signIn.value = SignInState.SignedOut
        assertEquals("v1", open().shown.download?.version)
    }

    @Test
    fun `a classic without a file, or without an answer about it, opens without the button`() {
        database.answers["get_story_page"] = storyPageJson(CLASSIC)
        database.answers["classic_download"] = "null"
        assertNull(open().shown.download)
        database.problems["classic_download"] = DataProblem.Offline
        val page = open().shown
        assertNull(page.download)
        assertEquals(LibraryShelf.READING, page.library?.shelf)
    }

    @Test
    fun `a member's story is never asked for a file`() {
        assertNull(open().shown.download)
        assertFalse("classic_download" in database.askedNames)
    }

    @Test
    fun `the page says under which name a file was saved`() {
        val story = open()
        story.fileSaved("Les Miserables.epub")
        assertEquals(StoryNotice.FileSaved("Les Miserables.epub"), story.notice.value)
    }

    @Test
    fun `a page that lost the reader's place is a problem`() {
        database.problems["story_library_state"] = DataProblem.Offline
        assertEquals(ScreenState.Problem(DataProblem.Offline), open().loader.state.value)
    }

    @Test
    fun `a story on no shelf and never opened still loads`() {
        database.answers["story_library_state"] = "null"
        val story = open()
        assertNull(story.shown.library)
        story.pickShelf(LibraryShelf.FINISHED)
        assertEquals(LibraryShelf.FINISHED, story.shown.library?.shelf)
    }

    @Test
    fun `taking a story off the library sends an empty shelf`() {
        val story = open()
        database.answers["set_library_shelf"] = """{"shelf":null}"""
        story.pickShelf(null)
        assertNull(story.shown.library?.shelf)
        val sent = assertNotNull(database.asked.last().second)
        assertEquals(JsonNull, sent["wanted_shelf"])
        story.pickShelf(LibraryShelf.SAVED)
        assertEquals(JsonPrimitive("saved"), database.asked.last().second?.get("wanted_shelf"))
    }

    @Test
    fun `a change that fails leaves the page as it was and says so`() {
        val story = open()
        database.problems["set_library_shelf"] = DataProblem.Offline
        story.pickShelf(LibraryShelf.FINISHED)
        assertEquals(LibraryShelf.READING, story.shown.library?.shelf)
        assertEquals(StoryNotice.ShelfNotSaved, story.notice.value)
        story.noticeShown()
        assertNull(story.notice.value)
    }

    @Test
    fun `following shows at once, and a refusal says why`() {
        val story = open()
        story.follow(true)
        assertTrue(story.shown.follow?.following == true)
        database.problems["follow_story"] = DataProblem.NotAllowed
        story.follow(false)
        assertEquals(StoryNotice.FollowNotAllowed, story.notice.value)
    }

    @Test
    fun `only a saved follow is told, for the question about notifications`() {
        var told = 0
        val story = StoryPageLoader(scope, signIn, StoryPageRepository(database, visit), "salt", onFollowed = { told++ })
        story.follow(true)
        assertEquals(1, told)
        story.follow(false)
        database.problems["follow_story"] = DataProblem.Offline
        story.follow(true)
        assertEquals(1, told)
    }

    @Test
    fun `liking a story shows at once, and a refusal says why`() {
        val story = open()
        assertEquals(false, story.shown.like?.liked)
        story.like(true)
        assertEquals(true, story.shown.like?.liked)
        database.problems["like_story"] = DataProblem.NotAllowed
        story.like(false)
        assertEquals(StoryNotice.LikeNotAllowed, story.notice.value)
        assertEquals(true, story.shown.like?.liked)
    }

    @Test
    fun `a story opens without Like when the like can't be read`() {
        database.problems["story_like_state"] = DataProblem.Offline
        val page = open().shown
        assertNull(page.like)
        assertEquals(LibraryShelf.READING, page.library?.shelf)
    }

    @Test
    fun `a classic reads its missing parts, and opens without them when they can't be read`() {
        database.answers["get_story_page"] =
            storyPageJson(""","writer":{"display_name":"ghemotoc","handle":"ghemotoc","bio":"","classic_author":{"name":"Mihai Eminescu"}}""")
        database.answers["classic_download"] = "null"
        database.answers["story_missing_parts"] = """[{"after_position":2,"title":"Floare albastră"}]"""
        assertEquals(listOf(MissingPart(afterPosition = 2, title = "Floare albastră")), open().shown.missing)
        database.problems["story_missing_parts"] = DataProblem.Offline
        assertEquals(emptyList(), open().shown.missing)
    }

    @Test
    fun `a story says which book of a series it is, and opens without that line when it can't be read`() {
        assertEquals("Under Slănic", open().shown.series?.seriesName)
        database.problems["story_series_line"] = DataProblem.Offline
        assertNull(open().shown.series)
    }

    @Test
    fun `a member's answer is saved before the work opens`() {
        database.answers["get_story_page"] = storyPageJson(""","mature_gate":"answer"""")
        val story = open()
        assertEquals(GateQuestion.ANSWER, story.shown.gate)
        database.problems["confirm_mature_content"] = DataProblem.Offline
        story.openWork(null)
        assertEquals(GateStep.Failed, story.gateStep.value)
        assertEquals(GateQuestion.ANSWER, story.shown.gate)
        database.problems.clear()
        story.openWork(null)
        assertNull(story.shown.gate)
    }

    @Test
    fun `a member's acceptance is sent with the words shown`() {
        database.answers["get_story_page"] = storyPageJson(""","mature_gate":"answer"""")
        val story = open()
        story.openWork(HistoricalAcceptance("2026-12-19", "en", "I accept.\nOpen it"))
        val (name, sent) = database.asked.last()
        assertEquals("confirm_historical_document", name)
        assertEquals(JsonPrimitive("I accept.\nOpen it"), sent?.get("shown_text"))
        assertNull(story.shown.gate)
    }

    @Test
    fun `a visitor's answer stays on the phone`() {
        signIn.value = SignInState.SignedOut
        database.answers["get_story_page"] = storyPageJson(""","mature_gate":"answer"""")
        val story = open()
        story.openWork(null)
        assertNull(story.shown.gate)
        assertTrue(visit.saidAdult)
        assertEquals(listOf("get_story_page", "story_series_line"), database.askedNames)
    }
}
