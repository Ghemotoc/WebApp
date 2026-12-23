/* The Inbox count on Home's bar: what it adds up, when it changes and what the badge says (APPS-HUB-4). */
package tech.ghemotoc.android.inbox

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.android.home.FakeHomeDatabase
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.inbox.InboxCountLoader
import tech.ghemotoc.ui.inbox.InboxCountRepository
import tech.ghemotoc.ui.inbox.badgeText

class InboxCountTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val signIn = MutableStateFlow(SignInState.Checking)
    private val database = FakeHomeDatabase(
        mutableMapOf("unread_message_count" to "2", "my_unread_notification_count" to "3"),
    )
    private val inbox = InboxCountLoader(scope, signIn, InboxCountRepository(database))

    @AfterTest
    fun stop() = scope.cancel()

    @Test
    fun `a member sees chats and notes added together`() {
        signIn.value = SignInState.SignedIn
        assertEquals(5, inbox.count.value)
    }

    @Test
    fun `a visitor has no Inbox and nothing is asked`() {
        signIn.value = SignInState.SignedOut
        inbox.refresh()
        assertNull(inbox.count.value)
        assertEquals(emptyList(), database.asked)
    }

    @Test
    fun `signing out takes the number away`() {
        signIn.value = SignInState.SignedIn
        signIn.value = SignInState.SignedOut
        assertNull(inbox.count.value)
    }

    @Test
    fun `coming back counts again`() {
        signIn.value = SignInState.SignedIn
        database.answers["unread_message_count"] = "0"
        inbox.refresh()
        assertEquals(3, inbox.count.value)
    }

    @Test
    fun `a count that can't be read leaves the number as it was`() {
        signIn.value = SignInState.SignedIn
        database.problems["my_unread_notification_count"] = DataProblem.Offline
        inbox.refresh()
        assertEquals(5, inbox.count.value)
    }

    @Test
    fun `a member whose count can't be read still has an Inbox`() {
        database.problems["unread_message_count"] = DataProblem.Offline
        signIn.value = SignInState.SignedIn
        assertEquals(0, inbox.count.value)
    }

    @Test
    fun `the badge says nothing at none, the number up to nine, then 9+`() {
        assertEquals(listOf(null, null, "1", "9", "9+", "9+"), listOf(-1, 0, 1, 9, 10, 250).map(::badgeText))
    }
}
