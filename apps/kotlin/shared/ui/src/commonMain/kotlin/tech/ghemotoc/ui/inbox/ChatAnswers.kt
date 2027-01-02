/*
 * What the database answers about chats (S1-E16-23; the website's src/features/messages/api/).
 * Who calls it: InboxRepository reads them; the Inbox's screens draw them.
 * What it calls next: nothing. ChatRulesTest covers chatFoot().
 *
 * No user ID, no age and no reason ever comes with a chat: the database only says what the
 * member can do now.
 */
package tech.ghemotoc.ui.inbox

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import tech.ghemotoc.core.database.ConversationStatus
import tech.ghemotoc.core.database.MyConversationsRpc
import tech.ghemotoc.core.rules.isTooLongForUsername
import tech.ghemotoc.core.rules.isTooShortForUsername
import tech.ghemotoc.ui.covers.coverWriterName

/** One chat in the list. @property preview the first words of the newest message, or null once it was removed. */
data class ChatRow(
    val handle: String,
    val name: String,
    val preview: String?,
    val isFromMe: Boolean,
    val isNew: Boolean,
    val isRequestToMe: Boolean,
    val saidNoThanks: Boolean,
    val isWaiting: Boolean,
    val lastMessageAt: String?,
)

/** The list's row, or null for a row without a person. */
internal fun MyConversationsRpc.Row.toChatRow(): ChatRow? {
    val handle = otherHandle ?: return null
    return ChatRow(
        handle = handle,
        name = coverWriterName(handle, otherDisplayName ?: handle),
        preview = lastMessagePreview,
        isFromMe = lastMessageFromMe == true,
        isNew = hasUnread == true,
        isRequestToMe = isRequestToMe == true,
        saidNoThanks = saidNoThanks == true,
        isWaiting = status == ConversationStatus.REQUEST && isRequestToMe != true,
        lastMessageAt = lastMessageAt,
    )
}

/**
 * One chat with one person.
 *
 * @property status null before the first message.
 * @property adultsSwitchStops the member's own setting stops the chat, and only they can change it.
 */
@Serializable
data class ChatAnswer(
    val handle: String,
    @SerialName("display_name") val displayName: String,
    val status: ConversationStatus? = null,
    @SerialName("is_request_to_me") val isRequestToMe: Boolean = false,
    @SerialName("is_waiting") val isWaiting: Boolean = false,
    @SerialName("said_no_thanks") val saidNoThanks: Boolean = false,
    @SerialName("ask_again_from") val askAgainFrom: String? = null,
    @SerialName("can_send") val canSend: Boolean = false,
    @SerialName("adults_switch_stops") val adultsSwitchStops: Boolean = false,
    val messages: List<MessageAnswer> = emptyList(),
) {
    /** The pen name, or "@username". */
    val shownName: String get() = coverWriterName(handle, displayName)
}

/** One message. @property body the text, or null once the moderation team removed it. */
@Serializable
data class MessageAnswer(
    val id: String,
    @SerialName("from_me") val isFromMe: Boolean = false,
    val body: String? = null,
    val at: String,
)

/** Someone the member can start a chat with. */
@Serializable
data class ChatPersonAnswer(val handle: String, @SerialName("display_name") val displayName: String) {
    /** The pen name, or "@username". */
    val shownName: String get() = coverWriterName(handle, displayName)
}

/** What stands at the foot of a chat. */
enum class ChatFoot {
    /** Accept or delete: the first message of someone the member doesn't follow. */
    AnswerRequest,

    /** The field and Send. */
    Write,

    /** They said no thanks, and from when another request is possible. */
    SaidNoThanks,

    /** The member's own setting stops it, with the way to change it. */
    AdultsOff,

    /** The first message waits for an answer. */
    Waiting,

    /** The other person can't be written to now. */
    NotTaking,
}

/** The foot for [chat]. The database decided; this only picks the line, in the website's order. */
fun chatFoot(chat: ChatAnswer): ChatFoot = when {
    chat.isRequestToMe -> ChatFoot.AnswerRequest
    chat.canSend -> ChatFoot.Write
    chat.saidNoThanks -> ChatFoot.SaidNoThanks
    chat.adultsSwitchStops -> ChatFoot.AdultsOff
    chat.isWaiting -> ChatFoot.Waiting
    else -> ChatFoot.NotTaking
}

/** The people whose pen name or username has [typed] in it; everyone while nothing is typed. */
fun peopleMatching(people: List<ChatPersonAnswer>, typed: String): List<ChatPersonAnswer> {
    val wanted = typed.trim().removePrefix("@")
    return people.filter { it.displayName.contains(wanted, ignoreCase = true) || it.handle.contains(wanted, ignoreCase = true) }
}

/**
 * The username that was typed, for someone who isn't in the list.
 *
 * @return null while it can't be a username, or when the list has them.
 */
fun typedHandle(people: List<ChatPersonAnswer>, typed: String): String? {
    val handle = typed.trim().removePrefix("@")
    // A username is one word; "/" can't be part of an address.
    val isPossible = !isTooShortForUsername(handle) && !isTooLongForUsername(handle) &&
        handle.none { it.isWhitespace() || it == '/' }
    return handle.takeIf { isPossible && people.none { person -> person.handle.equals(it, ignoreCase = true) } }
}
