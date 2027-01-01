/* A message from the team: loading it, its links, and deleting it (S1-E16-69). */
package tech.ghemotoc.android.inbox

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.android.home.FakeHomeDatabase
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.inbox.InboxRepository
import tech.ghemotoc.ui.inbox.MessagePart
import tech.ghemotoc.ui.inbox.TeamMessageAnswer
import tech.ghemotoc.ui.inbox.TeamMessageLoader
import tech.ghemotoc.ui.inbox.splitLinks

private const val SENT_AT = "2026-12-22T09:00:00+00:00"

class TeamMessageTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val signIn = MutableStateFlow(SignInState.SignedIn)
    private val database = FakeHomeDatabase(
        mutableMapOf(
            "my_team_message" to """{"words":"How are you?","sent_at":"$SENT_AT"}""",
            "mark_notifications_read" to "1",
            "delete_my_team_message" to "{}",
        ),
    )

    @AfterTest
    fun stop() = scope.cancel()

    private fun open() = TeamMessageLoader(scope, signIn, InboxRepository(database), "note-9")

    @Test
    fun `the message opens and its note is marked read once`() {
        val message = open()
        assertEquals(ScreenState.Ready(TeamMessageAnswer("How are you?", SENT_AT)), message.loader.state.value)
        message.loader.refreshQuietly()
        assertEquals(1, database.asked.count { it == "mark_notifications_read" })
        assertEquals("""{"notification_ids":["note-9"]}""", database.sent["mark_notifications_read"].toString())
    }

    @Test
    fun `a visitor gets the ways in and nothing is asked`() {
        signIn.value = SignInState.SignedOut
        assertEquals(ScreenState.Problem(DataProblem.SignedOut), open().loader.state.value)
        assertEquals(emptyList(), database.asked)
    }

    @Test
    fun `a message that was deleted is not found and its note stays as it was`() {
        database.answers["my_team_message"] = "null"
        assertEquals(ScreenState.Problem(DataProblem.NotFound), open().loader.state.value)
        assertFalse("mark_notifications_read" in database.asked)
    }

    @Test
    fun `a message that could not load can be tried again`() {
        database.problems["my_team_message"] = DataProblem.Offline
        val message = open()
        assertEquals(ScreenState.Problem(DataProblem.Offline), message.loader.state.value)
        database.problems.clear()
        message.loader.tryAgain()
        assertTrue(message.loader.state.value is ScreenState.Ready)
    }

    @Test
    fun `the page closes once the message is deleted and not before`() {
        val message = open()
        database.problems["delete_my_team_message"] = DataProblem.Offline
        message.delete()
        assertTrue(message.deleting.value.hasFailed)
        assertFalse(message.deleting.value.hasLeft)
        message.forgetFailure()
        assertFalse(message.deleting.value.hasFailed)

        database.problems.clear()
        message.delete()
        assertTrue(message.deleting.value.hasLeft)
        assertEquals("""{"target_notification_id":"note-9"}""", database.sent["delete_my_team_message"].toString())
    }

    @Test
    fun `an address becomes a link without the full stop after it`() {
        val parts = splitLinks("Call them: https://findahelpline.com/ro. Or write.")
        val expected = listOf(
            MessagePart("Call them: ", isLink = false),
            MessagePart("https://findahelpline.com/ro", isLink = true),
            MessagePart(". Or write.", isLink = false),
        )
        assertEquals(expected, parts)
    }

    @Test
    fun `only https addresses are links and no word is lost`() {
        assertEquals(listOf(MessagePart("http://a.example or 116 123", isLink = false)), splitLinks("http://a.example or 116 123"))
        val words = "https://a.example, https://b.example!"
        assertEquals(words, splitLinks(words).joinToString("") { it.text })
        assertEquals(emptyList(), splitLinks(""))
    }
}
