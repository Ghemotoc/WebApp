/* Chats: what stands at the foot, who can be picked, links to stories and why a message didn't go (S1-E16-23). */
package tech.ghemotoc.android.inbox

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.ui.inbox.ChatAnswer
import tech.ghemotoc.ui.inbox.ChatFoot
import tech.ghemotoc.ui.inbox.ChatPersonAnswer
import tech.ghemotoc.ui.inbox.SendFailure
import tech.ghemotoc.ui.inbox.StoryLink
import tech.ghemotoc.ui.inbox.chatFoot
import tech.ghemotoc.ui.inbox.failureFor
import tech.ghemotoc.ui.inbox.peopleMatching
import tech.ghemotoc.ui.inbox.storyLinksIn
import tech.ghemotoc.ui.inbox.typedHandle
import tech.ghemotoc.ui.inbox.withoutLastLink
import tech.ghemotoc.ui.navigation.AppRoute

private const val SITE = "https://example.test"

class ChatRulesTest {
    private val chat = ChatAnswer("inkwolf", "Ink Wolf")
    private val people = listOf(ChatPersonAnswer("inkwolf", "Ink Wolf"), ChatPersonAnswer("Ștefan", "Ștefan"))

    @Test
    fun `the field shows only when the database says the member can write`() {
        assertEquals(ChatFoot.Write, chatFoot(chat.copy(canSend = true)))
        assertEquals(ChatFoot.NotTaking, chatFoot(chat))
    }

    @Test
    fun `a chat that can't go on says which line of the website stands there`() {
        assertEquals(ChatFoot.AdultsOff, chatFoot(chat.copy(adultsSwitchStops = true)))
        assertEquals(ChatFoot.Waiting, chatFoot(chat.copy(isWaiting = true)))
        assertEquals(ChatFoot.SaidNoThanks, chatFoot(chat.copy(saidNoThanks = true)))
    }

    @Test
    fun `a chat with nobody's words yet opens, though the database answers null for its state`() {
        // What conversation_with() answers before the first message (S1-E16-23).
        val answer = """{"handle": "blocker", "status": null, "can_send": true, "messages": [], "is_waiting": null,
            "display_name": "blocker", "ask_again_from": null, "said_no_thanks": false, "is_request_to_me": null,
            "adults_switch_stops": false}"""
        assertEquals(ChatFoot.Write, chatFoot(DataJson.decodeFromString<ChatAnswer>(answer)))
    }

    @Test
    fun `a request is answered before anything is written`() {
        assertEquals(ChatFoot.AnswerRequest, chatFoot(chat.copy(isRequestToMe = true, canSend = true)))
    }

    @Test
    fun `people are found by pen name or username`() {
        assertEquals(listOf("inkwolf"), peopleMatching(people, "ink w").map { it.handle })
        assertEquals(listOf("Ștefan"), peopleMatching(people, "@ștef").map { it.handle })
        assertEquals(people, peopleMatching(people, " "))
    }

    @Test
    fun `a username that isn't in the list can be written to as it was typed`() {
        assertEquals("Mircea.P", typedHandle(people, " @Mircea.P "))
        assertEquals("作者", typedHandle(people, "@作者"))
        assertNull(typedHandle(people, "INKWOLF"))
        assertNull(typedHandle(people, "two words"))
        assertNull(typedHandle(people, "ab"))
        assertNull(typedHandle(people, "a/b"))
    }

    @Test
    fun `only links to this site's stories get a card`() {
        val text = "Read $SITE/s/salt-mine and $SITE/s/salt-mine/abcd1234. Not https://other.test/s/salt-mine or $SITE/u/inkwolf"
        val expected = listOf(
            StoryLink("salt-mine", AppRoute.Story("salt-mine")),
            StoryLink("salt-mine", AppRoute.Chapter("salt-mine", "abcd1234")),
        )
        assertEquals(expected, storyLinksIn(text, SITE))
    }

    @Test
    fun `a link at the end goes away under its card and one in the middle stays`() {
        assertEquals("This one:", withoutLastLink("This one: $SITE/s/salt-mine", SITE))
        assertEquals("", withoutLastLink("$SITE/s/salt-mine", SITE))
        assertEquals("$SITE/s/salt-mine is good", withoutLastLink("$SITE/s/salt-mine is good", SITE))
    }

    @Test
    fun `a message that didn't go says why and how long to wait`() {
        val limit = failureFor(DataResult.Failure(DataProblem.TooMany, "wait_minutes:12"))
        assertEquals(SendFailure(SendFailure.Reason.TooMany, 12), limit)
        assertEquals(60, failureFor(DataResult.Failure(DataProblem.TooMany)).minutes)
        assertEquals(SendFailure.Reason.NotTaking, failureFor(DataResult.Failure(DataProblem.NotAllowed)).reason)
        assertEquals(SendFailure.Reason.Unreachable, failureFor(DataResult.Failure(DataProblem.Offline)).reason)
    }
}
