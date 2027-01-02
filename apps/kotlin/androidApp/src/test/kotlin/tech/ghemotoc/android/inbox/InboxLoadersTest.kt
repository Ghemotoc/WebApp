/* The Inbox's lists and one chat: loading, reading, answering and sending (S1-E16-23). */
package tech.ghemotoc.android.inbox

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.runBlocking
import tech.ghemotoc.android.home.FakeHomeDatabase
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.inbox.ChatLoader
import tech.ghemotoc.ui.inbox.InboxNotice
import tech.ghemotoc.ui.inbox.InboxRepository
import tech.ghemotoc.ui.inbox.KeptMessages
import tech.ghemotoc.ui.inbox.MessageDraft
import tech.ghemotoc.ui.inbox.NotesLoader
import tech.ghemotoc.ui.inbox.RequestAnswer
import tech.ghemotoc.ui.inbox.RequestsLoader
import tech.ghemotoc.ui.inbox.SendFailure

private const val AT = "2026-12-23T10:00:00+00:00"

private fun notesJson(hasMore: Boolean, vararg ids: String): String {
    val notes = ids.joinToString { """{"id":"$it","kind":"new_follower","at":"$AT"}""" }
    return """{"unread":1,"has_more":$hasMore,"notifications":[$notes]}"""
}

private const val CHATS = """[
    {"other_handle":"mira","other_display_name":"mira","is_request_to_me":true,"last_message_preview":"Hel","last_message_at":"$AT"},
    {"other_handle":"inkwolf","other_display_name":"inkwolf","is_request_to_me":false,"last_message_at":"$AT"}]"""

private const val CHAT = """{"handle":"mira","display_name":"mira","is_request_to_me":true,
    "messages":[{"id":"m1","from_me":false,"body":"Hello, the whole of it","at":"$AT"}]}"""

class InboxLoadersTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val signIn = MutableStateFlow(SignInState.SignedIn)
    private val database = FakeHomeDatabase(
        mutableMapOf(
            "my_notifications" to notesJson(hasMore = true, "a", "b"),
            "mark_notifications_read" to "1",
            "my_conversations" to CHATS,
            "conversation_with" to CHAT,
            "answer_message_request" to "{}",
            "say_no_thanks_to_request" to "{}",
            "send_message" to "{}",
            "delete_conversation" to "{}",
        ),
        // A mark that isn't saved must not disturb the chat.
        mutableMapOf("mark_conversation_read" to DataProblem.Offline),
    )
    private val repository = InboxRepository(database)

    @AfterTest
    fun stop() = scope.cancel()

    @Test
    fun `a visitor gets the ways in and nothing is asked`() {
        signIn.value = SignInState.SignedOut
        val notes = NotesLoader(scope, signIn, repository)
        assertEquals(ScreenState.Problem(DataProblem.SignedOut), notes.loader.state.value)
        assertEquals(emptyList(), database.asked)
    }

    @Test
    fun `older notes join the list once each`() {
        val notes = NotesLoader(scope, signIn, repository)
        database.answers["my_notifications"] = notesJson(hasMore = false, "b", "c")
        notes.loadOlder()
        assertEquals(listOf("a", "b", "c"), notes.loader.page?.notes?.map { it.id })
        assertEquals(false, notes.loader.page?.hasOlder)
    }

    @Test
    fun `older notes that don't come keep the list and offer to try again`() {
        val notes = NotesLoader(scope, signIn, repository)
        database.problems["my_notifications"] = DataProblem.Offline
        notes.loadOlder()
        assertEquals(2, notes.loader.page?.notes?.size)
        assertEquals(true, notes.loader.page?.hasOlderFailed)
    }

    @Test
    fun `an opened note isn't new any more and Mark as read takes the rest`() {
        val notes = NotesLoader(scope, signIn, repository)
        notes.opened(notes.loader.page!!.notes.first())
        assertEquals(listOf(true, false), notes.loader.page?.notes?.map { it.isRead })
        notes.markAllRead()
        assertEquals(listOf(true, true), notes.loader.page?.notes?.map { it.isRead })
    }

    @Test
    fun `Mark as read that fails says so and changes nothing`() {
        val notes = NotesLoader(scope, signIn, repository)
        database.problems["mark_notifications_read"] = DataProblem.Offline
        notes.markAllRead()
        assertEquals(InboxNotice.NotMarked, notes.notice.value)
        assertEquals(listOf(false, false), notes.loader.page?.notes?.map { it.isRead })
    }

    @Test
    fun `requests come with their whole message and leave once answered`() {
        val requests = RequestsLoader(scope, signIn, repository)
        assertEquals(listOf<String?>("Hello, the whole of it"), requests.loader.page?.map { it.message?.body })
        requests.answer(requests.loader.page!!.first().row, RequestAnswer.NoThanks)
        assertEquals(emptyList(), requests.loader.page)
        assertEquals(InboxNotice.SaidNoThanks to "@mira", requests.notice.value?.let { it.first to it.second.name })
    }

    @Test
    fun `a request that couldn't be answered stays`() {
        val requests = RequestsLoader(scope, signIn, repository)
        database.problems["answer_message_request"] = DataProblem.Offline
        requests.answer(requests.loader.page!!.first().row, RequestAnswer.Accept)
        assertEquals(1, requests.loader.page?.size)
        assertEquals(InboxNotice.NotSaved to "@mira", requests.notice.value?.let { it.first to it.second.name })
    }

    @Test
    fun `a message leaves the field only once it has gone`() {
        val chat = ChatLoader(scope, signIn, repository, "mira")
        chat.type("Good evening")
        database.problems["send_message"] = DataProblem.Offline
        chat.send()
        assertEquals("Good evening", chat.writing.value.text)
        assertEquals(SendFailure.Reason.Unreachable, chat.writing.value.failure?.reason)

        database.problems.remove("send_message")
        chat.send()
        assertEquals("", chat.writing.value.text)
        assertNull(chat.writing.value.failure)
        assertFalse(chat.writing.value.isSaving)
    }

    @Test
    fun `an empty message isn't sent`() {
        val chat = ChatLoader(scope, signIn, repository, "mira")
        chat.type("  ")
        chat.send()
        assertEquals(SendFailure.Reason.Empty, chat.writing.value.failure?.reason)
        assertFalse("send_message" in database.asked)
    }

    @Test
    fun `the page closes once the chat is deleted and not before`() {
        val chat = ChatLoader(scope, signIn, repository, "mira")
        database.problems["delete_conversation"] = DataProblem.Offline
        chat.deleteChat()
        assertFalse(chat.writing.value.hasLeft)
        assertTrue(chat.writing.value.hasAnswerFailed)

        database.problems.remove("delete_conversation")
        chat.deleteChat()
        assertTrue(chat.writing.value.hasLeft)
    }

    @Test
    fun `somebody who can't be written to is not found`() {
        database.answers["conversation_with"] = "null"
        val chat = ChatLoader(scope, signIn, repository, "nobody")
        assertEquals(ScreenState.Problem(DataProblem.NotFound), chat.loader.state.value)
    }

    @Test
    fun `New chat offers a typed username only when a chat can open`() = runBlocking {
        fun answer(canSend: Boolean, status: String) =
            """{"handle":"mira","display_name":"mira","status":$status,"can_send":$canSend,"is_waiting":null}"""
        database.answers["conversation_with"] = answer(canSend = true, status = "null")
        assertEquals("mira", repository.personToWrite("Mira")?.handle)
        // A 16-year-old who takes no messages from adults: known to the database, but not to write to.
        database.answers["conversation_with"] = answer(canSend = false, status = "null")
        assertNull(repository.personToWrite("mira"))
        // An earlier chat can still be read.
        database.answers["conversation_with"] = answer(canSend = false, status = "\"request\"")
        assertEquals("mira", repository.personToWrite("mira")?.handle)
        // A 14-year-old, for an adult, and a name nobody has: the same answer.
        database.answers["conversation_with"] = "null"
        assertNull(repository.personToWrite("mira"))
    }

    @Test
    fun `words not sent yet are there when the chat opens again and gone once they are sent`() {
        val kept = KeptMessages()
        ChatLoader(scope, signIn, repository, "mira", MessageDraft(kept, { "ana" }, "mira")).type("Good evening")
        val again = ChatLoader(scope, signIn, repository, "mira", MessageDraft(kept, { "ana" }, "mira"))
        assertEquals("Good evening", again.writing.value.text)
        assertEquals("", ChatLoader(scope, signIn, repository, "teo", MessageDraft(kept, { "ana" }, "teo")).writing.value.text)

        database.problems["send_message"] = DataProblem.Offline
        again.send()
        assertEquals("Good evening", kept.read("ana", "mira"))
        database.problems.remove("send_message")
        again.send()
        assertEquals("", kept.read("ana", "mira"))
    }

    @Test
    fun `a page behind another one of the same chat forgets the words that were sent there`() {
        val kept = KeptMessages()
        val behind = ChatLoader(scope, signIn, repository, "mira", MessageDraft(kept, { "ana" }, "mira"))
        behind.type("Good evening")
        ChatLoader(scope, signIn, repository, "mira", MessageDraft(kept, { "ana" }, "mira")).send()
        behind.comeBack()
        assertEquals("", behind.writing.value.text)
    }

    @Test
    fun `another account never gets the words of the one before`() {
        val kept = KeptMessages()
        kept.keep("ana", "mira", "Good evening")
        assertNull(kept.read("teo", "mira"))
        kept.keep("teo", "mira", "Hi")
        assertNull(kept.read("ana", "mira"))
    }
}
