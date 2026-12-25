/*
 * A member's own support requests (S1-E16-22; on the website src/features/support/, story S1-E11-13).
 * Who calls it: Support requests, one request and Ask for help, through GhemotocBackend.support.
 * What it calls next: create_my_support_ticket(), reply_my_support_ticket(), my_support_tickets()
 * and my_support_ticket(). The database shows a member only their own requests and none of the
 * notes the team keeps.
 *
 * What the member writes is sent and never logged (CLAUDE.md rule 12).
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.nullable
import tech.ghemotoc.core.database.CreateMySupportTicketRpc
import tech.ghemotoc.core.database.MySupportTicketRpc
import tech.ghemotoc.core.database.MySupportTicketsRpc
import tech.ghemotoc.core.database.ReplyMySupportTicketRpc
import tech.ghemotoc.core.database.SupportTicketCategory
import tech.ghemotoc.core.database.SupportTicketStatus

/** The longest subject and message; the database checks the same. */
const val SUPPORT_SUBJECT_MAX_LENGTH = 150
const val SUPPORT_MESSAGE_MAX_LENGTH = 4_000

/**
 * One request in the list.
 *
 * @property isAnswered the team wrote last and the request is still open.
 */
data class SupportRequestLine(
    val number: Int,
    val subject: String,
    val status: SupportTicketStatus,
    val lastMessageAt: String?,
    val isAnswered: Boolean,
)

/** One message of a request; [at] is ISO 8601. */
@Serializable
data class SupportMessage(@SerialName("from_team") val isFromTeam: Boolean, val body: String, val at: String)

/** A request with its messages, the oldest first. @property mergedInto the request it continues as, or null. */
@Serializable
data class SupportThread(
    val number: Int,
    val subject: String,
    val status: SupportTicketStatus,
    @SerialName("merged_into") val mergedInto: Int? = null,
    val messages: List<SupportMessage> = emptyList(),
) {
    /** An answer opens a closed request again (S1-E11-115); only a joined one takes none, its number goes on elsewhere. */
    val takesAnswers: Boolean get() = mergedInto == null
}

/** The answer to a new request. */
@Serializable
private data class CreatedRequest(val number: Int)

/** The states in which "We answered" is news; a closed request says so instead. */
private val openStates = setOf(SupportTicketStatus.NEW, SupportTicketStatus.OPEN, SupportTicketStatus.PENDING_ON_USER)

/** Reads and writes support requests. */
class SupportRepository internal constructor(private val calls: DatabaseCalls) {
    /** The member's requests, the latest first. */
    suspend fun requests(): DataResult<List<SupportRequestLine>> =
        calls.call(MySupportTicketsRpc.NAME, null, MySupportTicketsRpc.result).map { rows -> rows.mapNotNull(::requestLine) }

    /** One request, or a NotFound failure when it isn't this member's. */
    suspend fun request(number: Int): DataResult<SupportThread> {
        val answer = calls.call(
            MySupportTicketRpc.NAME,
            MySupportTicketRpc.Args(ticketNumber = number.toDouble()),
            MySupportTicketRpc.Args.serializer(),
            SupportThread.serializer().nullable,
        )
        return when (answer) {
            is DataResult.Failure -> answer
            is DataResult.Success -> answer.value?.let { DataResult.Success(it) } ?: DataResult.Failure(DataProblem.NotFound)
        }
    }

    /** Sends a new request. @return its number. */
    suspend fun ask(category: SupportTicketCategory, subject: String, message: String): DataResult<Int> =
        calls.call(
            CreateMySupportTicketRpc.NAME,
            CreateMySupportTicketRpc.Args(body = message.trim(), category = category, subject = subject.trim()),
            CreateMySupportTicketRpc.Args.serializer(),
            CreatedRequest.serializer(),
        ).map { it.number }

    /** Adds an answer; a closed request opens again. */
    suspend fun answer(number: Int, message: String): DataResult<Boolean> =
        calls.call(
            ReplyMySupportTicketRpc.NAME,
            ReplyMySupportTicketRpc.Args(body = message.trim(), ticketNumber = number.toDouble()),
            ReplyMySupportTicketRpc.Args.serializer(),
            ReplyMySupportTicketRpc.result,
        )
}

/** The line for one row, or null for a row without its number or state. */
private fun requestLine(row: MySupportTicketsRpc.Row): SupportRequestLine? {
    val number = row.number ?: return null
    val status = row.status ?: return null
    return SupportRequestLine(
        number.toInt(),
        row.subject.orEmpty(),
        status,
        row.lastMessageAt,
        isAnswered = row.teamRepliedLast == true && status in openStates,
    )
}

/** The minutes in the database's hint "wait_minutes:12", or null when it gave none. */
fun waitMinutes(hint: String?): Int? = hint?.substringAfter("wait_minutes:", "")?.toIntOrNull()
