/*
 * Reads and changes the member's notifications and chats (S1-E16-23; the website's
 * src/features/notifications/api/ and src/features/messages/api/).
 * Who calls it: NotesLoader, ChatsLoader, RequestsLoader, ChatLoader, NewChatViewModel and
 * TeamMessageLoader.
 * What it calls next: the same database functions as the website. They decide who may write to
 * whom and what this member sees; nothing here is logged (CLAUDE.md rule 12).
 */
package tech.ghemotoc.ui.inbox

import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.coroutineScope
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.nullable
import kotlinx.serialization.json.JsonElement
import tech.ghemotoc.core.database.AnswerMessageRequestRpc
import tech.ghemotoc.core.database.ConversationWithRpc
import tech.ghemotoc.core.database.DeleteConversationRpc
import tech.ghemotoc.core.database.DeleteMyTeamMessageRpc
import tech.ghemotoc.core.database.MarkConversationReadRpc
import tech.ghemotoc.core.database.MarkNotificationsReadRpc
import tech.ghemotoc.core.database.MyConversationsRpc
import tech.ghemotoc.core.database.MyNotificationsRpc
import tech.ghemotoc.core.database.MyTeamMessageRpc
import tech.ghemotoc.core.database.NewChatPeopleRpc
import tech.ghemotoc.core.database.SayNoThanksToRequestRpc
import tech.ghemotoc.core.database.SendMessageRpc
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.call

/** A request in the list, with its whole first message where that could be read. */
data class RequestContent(val row: ChatRow, val message: MessageAnswer?)

/** The member's Inbox. */
class InboxRepository(private val calls: DatabaseCalls) {
    // ---- Notifications ----

    /** The newest notes, or those after the note from [olderThan]. */
    suspend fun notes(olderThan: String? = null): DataResult<NotesAnswer> = calls.call(
        MyNotificationsRpc.NAME,
        MyNotificationsRpc.Args(olderThan = olderThan),
        MyNotificationsRpc.Args.serializer(),
        NotesAnswer.serializer(),
    )

    /** Marks the notes [ids] as read, or all of them. */
    suspend fun markNotesRead(ids: List<String>? = null): DataResult<Double> = calls.call(
        MarkNotificationsReadRpc.NAME,
        MarkNotificationsReadRpc.Args(ids),
        MarkNotificationsReadRpc.Args.serializer(),
        MarkNotificationsReadRpc.result,
    )

    /** The team's message that came with the note [noteId], or NotFound once it was deleted. */
    suspend fun teamMessage(noteId: String): DataResult<TeamMessageAnswer> {
        val answer = calls.call(
            MyTeamMessageRpc.NAME,
            MyTeamMessageRpc.Args(noteId),
            MyTeamMessageRpc.Args.serializer(),
            TeamMessageAnswer.serializer().nullable,
        )
        return when (answer) {
            is DataResult.Failure -> answer
            is DataResult.Success -> answer.value?.let { DataResult.Success(it) } ?: DataResult.Failure(DataProblem.NotFound)
        }
    }

    /** Deletes the team's message and its note for good. */
    suspend fun deleteTeamMessage(noteId: String): DataResult<Unit> = calls.call(
        DeleteMyTeamMessageRpc.NAME,
        DeleteMyTeamMessageRpc.Args(noteId),
        DeleteMyTeamMessageRpc.Args.serializer(),
        DeleteMyTeamMessageRpc.result,
    )

    // ---- Chats ----

    /** Every chat and request, the newest first. */
    suspend fun chats(): DataResult<List<ChatRow>> =
        when (val answer = calls.call(MyConversationsRpc.NAME, null, MyConversationsRpc.result)) {
            is DataResult.Failure -> answer
            is DataResult.Success -> DataResult.Success(answer.value.mapNotNull { it.toChatRow() })
        }

    /** The requests that wait for an answer, each with its message. */
    suspend fun requests(): DataResult<List<RequestContent>> = coroutineScope {
        val rows = when (val answer = chats()) {
            is DataResult.Failure -> return@coroutineScope answer
            is DataResult.Success -> answer.value.filter { it.isRequestToMe }
        }
        // The list only has a message's first words, so each one is read as well.
        val requests = rows.map { row ->
            async { RequestContent(row, (chat(row.handle) as? DataResult.Success)?.value?.messages?.firstOrNull { !it.isFromMe }) }
        }
        DataResult.Success(requests.awaitAll())
    }

    /**
     * The person behind a typed username, only when the member can open a chat with them (S1-E16-101).
     *
     * The database answers the same for an unknown name and for somebody the member may not write to
     * (an adult and a 14-year-old), so the page says the same too. An earlier chat still opens.
     *
     * @return null when there is nobody to write to. Without a connection the typed name comes back,
     *   and the chat page then says what is wrong and offers to try again.
     */
    suspend fun personToWrite(handle: String): ChatPersonAnswer? = when (val answer = chat(handle)) {
        is DataResult.Success -> answer.value.takeIf { it.canSend || it.status != null }
            ?.let { ChatPersonAnswer(it.handle, it.displayName) }
        is DataResult.Failure -> ChatPersonAnswer(handle, "@$handle").takeIf { answer.problem != DataProblem.NotFound }
    }

    /** The chat with [handle], or NotFound when nobody can be written to under that name. */
    suspend fun chat(handle: String): DataResult<ChatAnswer> {
        val answer = calls.call(
            ConversationWithRpc.NAME,
            ConversationWithRpc.Args(handle),
            ConversationWithRpc.Args.serializer(),
            ChatAnswer.serializer().nullable,
        )
        return when (answer) {
            is DataResult.Failure -> answer
            is DataResult.Success -> answer.value?.let { DataResult.Success(it) } ?: DataResult.Failure(DataProblem.NotFound)
        }
    }

    /** Sends [text]; a refusal says why in its problem. */
    suspend fun send(handle: String, text: String): DataResult<JsonElement> =
        calls.call(SendMessageRpc.NAME, SendMessageRpc.Args(text, handle), SendMessageRpc.Args.serializer(), SendMessageRpc.result)

    /** The member has seen what [handle] wrote. */
    suspend fun markChatRead(handle: String): DataResult<Unit> = calls.call(
        MarkConversationReadRpc.NAME,
        MarkConversationReadRpc.Args(handle),
        MarkConversationReadRpc.Args.serializer(),
        MarkConversationReadRpc.result,
    )

    /** Accepts the request from [handle], or deletes it without telling them. */
    suspend fun answerRequest(handle: String, shouldAccept: Boolean): DataResult<JsonElement> = calls.call(
        AnswerMessageRequestRpc.NAME,
        AnswerMessageRequestRpc.Args(senderHandle = handle, shouldAccept = shouldAccept),
        AnswerMessageRequestRpc.Args.serializer(),
        AnswerMessageRequestRpc.result,
    )

    /** Sends the short kind reply; [handle] can't ask again for a while. */
    suspend fun sayNoThanks(handle: String): DataResult<JsonElement> = calls.call(
        SayNoThanksToRequestRpc.NAME,
        SayNoThanksToRequestRpc.Args(handle),
        SayNoThanksToRequestRpc.Args.serializer(),
        SayNoThanksToRequestRpc.result,
    )

    /** Takes the chat out of this member's Inbox. */
    suspend fun deleteChat(handle: String): DataResult<JsonElement> = calls.call(
        DeleteConversationRpc.NAME,
        DeleteConversationRpc.Args(handle),
        DeleteConversationRpc.Args.serializer(),
        DeleteConversationRpc.result,
    )

    /** The people the member follows who can get a message from them. */
    suspend fun newChatPeople(): DataResult<List<ChatPersonAnswer>> =
        calls.call(NewChatPeopleRpc.NAME, null, ListSerializer(ChatPersonAnswer.serializer()))
}
