/*
 * Moves between chats beside each other the way a finger and a keyboard do (S1-E16-34): a message
 * being typed is never lost, the list closes and opens, and a narrow window keeps the open chat.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over TwoChatsAccount; the fingers of EditorWalk.kt.
 */
package tech.ghemotoc.android.pictures

import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val CLOSE_LIST = "Close chat list"
private const val OPEN_LIST = "Open chat list"
private const val MESSAGE_FIELD = "Message to"
private const val AT = "2026-12-23T10:00:00+00:00"

/** An account with two chats and one request. */
private class TwoChatsAccount : DatabaseCalls {
    private val messages = mapOf(
        "mira" to mutableListOf(false to "The tide is out."),
        "teo" to mutableListOf(false to "Chapter six made me laugh."),
        "bianca" to mutableListOf(false to "Hello, may I read it?"),
    )

    /** The people whose first message still waits for an answer. */
    private val requests = mutableSetOf("bianca")

    /** The people whose chat was deleted. */
    private val gone = mutableSetOf<String>()

    /** What the member sent to [handle]. */
    fun sentTo(handle: String): List<String> = messages.getValue(handle).filter { it.first }.map { it.second }

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        val words = args?.values.orEmpty().mapNotNull { runCatching { it.jsonPrimitive.contentOrNull }.getOrNull() }
        val person = messages.keys.firstOrNull { it in words }
        val answer = when (name) {
            "my_notifications" -> """{"unread":0,"has_more":false,"notifications":[]}"""
            "my_conversations" -> messages.keys.filter { it !in gone }.joinToString(",", "[", "]") { rowOf(it) }
            "conversation_with" -> person?.let { chatWith(it) } ?: "null"
            "send_message" -> {
                messages.getValue(person!!).add(true to words.first { it != person })
                "{}"
            }
            "answer_message_request" -> {
                requests.remove(person)
                "{}"
            }
            "delete_conversation" -> {
                gone.add(person!!)
                "{}"
            }
            "mark_conversation_read" -> "null"
            else -> return DataResult.Failure(DataProblem.ServerError)
        }
        return DataResult.Success(DataJson.decodeFromString(result, answer))
    }

    private fun rowOf(handle: String): String {
        val (isFromMe, body) = messages.getValue(handle).last()
        return """{"other_handle":"$handle","other_display_name":"$handle","last_message_preview":"$body","last_message_from_me":$isFromMe,
            "last_message_at":"$AT","is_request_to_me":${handle in requests},"has_unread":true}"""
    }

    private fun chatWith(handle: String): String {
        val list = messages.getValue(handle).mapIndexed { index, (isFromMe, body) ->
            """{"id":"$handle-$index","from_me":$isFromMe,"body":"$body","at":"$AT"}"""
        }
        val isRequest = handle in requests
        return """{"handle":"$handle","display_name":"$handle","is_request_to_me":$isRequest,"can_send":${!isRequest},"messages":$list}"""
    }
}

private fun openInbox(account: TwoChatsAccount, route: AppRoute = AppRoute.Inbox): OpenApp {
    val backend = GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account)
    return openApp(Shot("chats-walk", TopLevelDestination.Home, route, Device.Tablet), backend)
}

/** Whether a row or a message contains [words]; a row's own name is only its time, "4 days ago". */
private fun OpenApp.showsText(words: String): Boolean {
    // A pane that just came has no parts before it is measured.
    measureParts()
    return nodes.any { node -> node.config.getOrNull(SemanticsProperties.Text).orEmpty().any { words.withPlainSpaces() in it.text.withPlainSpaces() } }
}

/** The whole walk; each step fails with its own words. */
fun walkBetweenChats() {
    val account = TwoChatsAccount()
    val app = openInbox(account)

    // Step 1: the chats stand beside an empty page, and can't be closed while nothing else is there.
    app.tapOn("Messages")
    app.waitFor("the chats") { app.showsText("The tide is out.") && app.shows("Pick a chat") }
    assertFalse(app.shows(CLOSE_LIST), "Closing the list would leave an empty page.")

    // Step 2: words typed in one chat are still there after a look at another one.
    app.tapOn("@mira")
    app.waitFor("the chat") { app.showsPart("$MESSAGE_FIELD @mira") }
    app.type("On my way", "$MESSAGE_FIELD @mira")
    app.tapOn("@teo")
    app.waitFor("the other chat") { app.showsPart("$MESSAGE_FIELD @teo") }
    assertFalse(app.holdsText("On my way"), "Words for one person never stand in another person's chat.")
    app.tapOn("@mira")
    app.waitFor("the words again") { app.holdsText("On my way") }

    // Step 3: the list closes and opens.
    app.tapOn(CLOSE_LIST)
    assertTrue(app.shows(OPEN_LIST) && !app.showsText("Chapter six"), "The list is closed.")

    // Step 4: too narrow for both, the chat stays in front with the words, and they go once.
    app.measureWindowAs(widthInDp = 800)
    app.waitFor("the chat alone") { app.shows("Back") && app.holdsText("On my way") }
    assertFalse(app.shows(OPEN_LIST), "One page at a time has no list to open.")
    app.tapOn("Send")
    app.waitFor("the message sent") { account.sentTo("mira") == listOf("On my way") }
    app.measureWindowAs(widthInDp = null)
    app.waitFor("the list still closed") { app.shows(OPEN_LIST) }
    assertFalse(app.holdsText("On my way"), "A sent message leaves every field.")
    app.tapOn(OPEN_LIST)
    app.waitFor("the message in the list") { app.showsText("You: On my way") }

    // Step 5: a chat that is deleted leaves the list and the empty page behind.
    app.tapOn("More options")
    app.tapOn("Delete chat")
    // The same words again on the window that asks first.
    app.waitFor("the question") { app.shows("Keep the chat") }
    app.tapOn("Delete chat")
    app.waitFor("the empty page") { app.shows("Pick a chat") && !app.showsText("@mira") }
    app.close()
    answerARequestBesideTheChats()
}

/** Accepting a request opens its chat beside the list, and the row Requests goes. */
private fun answerARequestBesideTheChats() {
    val account = TwoChatsAccount()
    val app = openInbox(account, AppRoute.MessageRequests)
    app.waitFor("the requests with the chats") { app.showsText("Hello, may I read it?") && app.showsText("Chapter six") }
    app.tapOn("Accept the request from @bianca")
    app.waitFor("the new chat") { app.showsPart("$MESSAGE_FIELD @bianca") }
    app.waitFor("the new chat in the list") { app.shows("Close chat list") && !app.showsText("Requests") }
    assertEquals(emptyList(), account.sentTo("bianca"))
    app.close()
}
