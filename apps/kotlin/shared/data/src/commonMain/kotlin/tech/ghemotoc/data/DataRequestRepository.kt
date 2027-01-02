/*
 * The member's own data requests: what they asked us to send, move, correct or delete, until when
 * we answer, the files of a copy we sent, and "Was it you?" (S1-E16-100; the website's
 * myDataRequests.ts, story S1-E11-09; GDPR art. 15 to 20).
 * Who calls it: Settings › Data requests, through GhemotocBackend.dataRequests.
 * What it calls next: my_data_requests(), answer_data_request() and AccountFiles.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.ListSerializer
import tech.ghemotoc.core.database.AnswerDataRequestRpc
import tech.ghemotoc.core.database.MyDataRequestsRpc

/** The state of a request that still waits for us. */
private const val OPEN = "open"

/** Where "Was it you?" stands for a request that came from outside the account. */
private const val ASKED = "asked"
private const val CONFIRMED = "confirmed"
private const val DENIED = "denied"

/** What the database says when a request no longer waits for the member's yes or no. */
private val NOT_WAITING = setOf("not_waiting", "no_such_request")

/**
 * One file of a copy we sent. It is there for seven days.
 *
 * @property fileName the name it is kept under.
 * @property displayName the name it is saved under, such as "rain.docx".
 */
@Serializable
data class DataRequestFile(
    @SerialName("file_name") val fileName: String,
    @SerialName("display_name") val displayName: String,
    @SerialName("file_size") val bytes: Long? = null,
    @SerialName("expires_at") val expiresAt: String,
)

/**
 * One request.
 *
 * @property reference the number the member and the team both use, "D-000001".
 * @property type what was asked for: copy, move, correct, delete or other.
 * @property channel how it reached us: in_app, email or post.
 * @property receivedOn the day it reached us, "2026-12-28".
 * @property deadline the day we answer by.
 * @property extensionReason why we need longer, or null.
 */
@Serializable
data class DataRequest(
    val reference: String,
    @SerialName("request_type") val type: String,
    val channel: String,
    @SerialName("received_on") val receivedOn: String,
    val deadline: String,
    @SerialName("extension_reason") val extensionReason: String? = null,
    private val identity: String,
    private val state: String,
    val files: List<DataRequestFile> = emptyList(),
) {
    val isOpen: Boolean get() = state == OPEN

    /** True while we wait for the member to say whether the request was theirs. */
    val asksWhoSentIt: Boolean get() = isOpen && identity == ASKED

    /** The member said it was them. */
    val isConfirmed: Boolean get() = identity == CONFIRMED

    /** The member said it wasn't them. */
    val isDenied: Boolean get() = identity == DENIED
}

/** Reads the requests and sends the member's yes or no. */
class DataRequestRepository internal constructor(private val calls: DatabaseCalls, private val files: AccountFiles) {
    /** The requests, the newest first. */
    suspend fun requests(): DataResult<List<DataRequest>> =
        calls.call(MyDataRequestsRpc.NAME, null, ListSerializer(DataRequest.serializer()))

    /**
     * Says whether the request was the member's.
     *
     * @return a failure for which [DataResult.Failure.noLongerWaits] is true when nobody waits for
     *   the answer any more.
     */
    suspend fun answer(reference: String, isMine: Boolean): DataResult<Unit> =
        calls.call(
            AnswerDataRequestRpc.NAME,
            AnswerDataRequestRpc.Args(isMine = isMine, requestReference = reference),
            AnswerDataRequestRpc.Args.serializer(),
            AnswerDataRequestRpc.result,
        ).map { }

    /** An address that downloads [file]; it works for one minute, and only for its owner. */
    suspend fun address(file: DataRequestFile): DataResult<String> = files.copyAddress(file.fileName, file.displayName)
}

/** True when the request was already answered or closed. */
val DataResult.Failure.noLongerWaits: Boolean get() = hint in NOT_WAITING
