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
import tech.ghemotoc.ui.story.StoryNotice
import tech.ghemotoc.ui.story.StoryPageContent
import tech.ghemotoc.ui.story.StoryPageLoader
import tech.ghemotoc.ui.story.StoryPageRepository
import tech.ghemotoc.ui.story.VisitAnswers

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
    fun `a visitor's page asks for the story alone`() {
        signIn.value = SignInState.SignedOut
        val page = open().shown
        assertFalse(page.isMember)
        assertNull(page.library)
        assertEquals(listOf("get_story_page"), database.askedNames)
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
        assertEquals(listOf("get_story_page"), database.askedNames)
    }
}
