/*
 * Loading a writer's page and following or unblocking them (APPS-HUB-6).
 * Unconfined runs each call at once, so a test reads the state straight after an action.
 */
package tech.ghemotoc.android.writer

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
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.writer.WriterContent
import tech.ghemotoc.ui.writer.WriterLoader
import tech.ghemotoc.ui.writer.WriterNotice
import tech.ghemotoc.ui.writer.WriterRepository

class WriterLoaderTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val signIn = MutableStateFlow(SignInState.SignedIn)
    private val database = FakeWriterDatabase()
    private val onlineNow = mutableSetOf<String>()

    @AfterTest
    fun stop() = scope.cancel()

    private fun open(): WriterLoader = WriterLoader(scope, signIn, WriterRepository(database, "en"), "inkwolf", isOnline = { it in onlineNow })

    private val WriterLoader.shown: WriterContent get() = assertNotNull(loader.page)

    @Test
    fun `a member sees the writer, three stories and the way to the rest`() {
        val page = open().shown
        assertEquals("Ink Wolf", page.profile.displayName)
        assertEquals(1284, page.follow.followerCount)
        assertEquals(listOf("salt", "lift", "square"), page.firstStories.map { it.slug })
        assertTrue(page.hasMoreStories)
        assertEquals(2, page.publicShelves)
        assertTrue(page.canFollow)
    }

    @Test
    fun `the circle has the writer's colour, and the page opens without it`() {
        assertEquals("sage", open().shown.circleColour)
        database.problems["profile_avatar_look"] = DataProblem.ServerError
        assertNull(open().shown.circleColour)
    }

    @Test
    fun `a visitor reads the page without a Follow button`() {
        signIn.value = SignInState.SignedOut
        assertFalse(open().shown.canFollow)
    }

    @Test
    fun `nobody follows themselves or someone they block`() {
        database.answers["get_writer_profile"] = profileJson(isMe = true)
        assertFalse(open().shown.canFollow)
        database.answers["get_writer_profile"] = profileJson(iBlocked = true)
        assertFalse(open().shown.canFollow)
    }

    @Test
    fun `a writer shows as online while the database says so`() {
        val writer = open()
        writer.askOnline()
        assertFalse(writer.isWriterOnline.value)
        onlineNow += "inkwolf"
        writer.askOnline()
        assertTrue(writer.isWriterOnline.value)
        onlineNow.clear()
        writer.askOnline()
        assertFalse(writer.isWriterOnline.value)
    }

    @Test
    fun `nobody asks whether they are online themselves, and a visitor never asks`() {
        assertTrue(open().shown.canBeOnline)
        database.answers["get_writer_profile"] = profileJson(isMe = true)
        assertFalse(open().shown.canBeOnline)
        database.answers["get_writer_profile"] = profileJson()
        signIn.value = SignInState.SignedOut
        assertFalse(open().shown.canBeOnline)
    }

    @Test
    fun `an unknown writer isn't available`() {
        database.answers["get_writer_profile"] = "null"
        assertEquals(ScreenState.Problem(DataProblem.NotFound), open().loader.state.value)
    }

    @Test
    fun `a page without its follower count is a problem, not a writer nobody follows`() {
        database.problems["writer_follow_state"] = DataProblem.Offline
        assertEquals(ScreenState.Problem(DataProblem.Offline), open().loader.state.value)
    }

    @Test
    fun `a limited profile answers nothing for its activity and still shows`() {
        database.answers["profile_activity"] = "null"
        assertEquals(0, open().shown.publicShelves)
    }

    @Test
    fun `following shows the new count at once`() {
        val writer = open()
        database.answers["follow_writer"] = """{"following":true,"follower_count":1285}"""
        writer.follow(true)
        assertTrue(writer.shown.follow.following)
        assertEquals(1285, writer.shown.follow.followerCount)
    }

    @Test
    fun `a follow that didn't save leaves the button and says so`() {
        val writer = open()
        database.problems["follow_writer"] = DataProblem.Offline
        writer.follow(true)
        assertFalse(writer.shown.follow.following)
        assertEquals(WriterNotice.FollowNotSaved, writer.notice.value)
        database.problems["follow_writer"] = DataProblem.NotAllowed
        writer.follow(true)
        assertEquals(WriterNotice.FollowNotAllowed, writer.notice.value)
    }

    @Test
    fun `unblocking loads the page again with the stories`() {
        database.answers["get_writer_profile"] = profileJson(iBlocked = true)
        val writer = open()
        assertTrue(writer.shown.profile.iBlocked)
        database.answers["get_writer_profile"] = profileJson()
        writer.unblock()
        assertFalse(writer.shown.profile.iBlocked)
        assertEquals("false", database.questions.single { it.name == "set_block" }["should_block"])
    }

    @Test
    fun `a failed unblock keeps the page and says so`() {
        database.answers["get_writer_profile"] = profileJson(iBlocked = true)
        val writer = open()
        database.problems["set_block"] = DataProblem.Offline
        writer.unblock()
        assertTrue(writer.shown.profile.iBlocked)
        assertEquals(WriterNotice.NotUnblocked, writer.notice.value)
    }
}
