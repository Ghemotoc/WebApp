/*
 * Closing the account and keeping it after all (APPS-ME-2; story S1-E13-03 on the website,
 * src/features/account-deletion/).
 * Who calls it: AccountDeletionKeeper, which every screen shares.
 * What it calls next: my_account_deletion(), request_account_deletion() and
 * cancel_account_deletion(), which hold every rule: the fresh log-in, the days and what is hidden.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonElement
import tech.ghemotoc.core.database.CancelAccountDeletionRpc
import tech.ghemotoc.core.database.MyAccountDeletionRpc
import tech.ghemotoc.core.database.RequestAccountDeletionRpc
import kotlin.time.Instant

/** The hint with which the database asks for a fresh log-in. */
const val SIGN_IN_AGAIN_HINT: String = "sign_in_again"

/** The days until a closed account is deleted, when the database doesn't say. */
private const val USUAL_DELETION_DAYS = 14

/** Whether the signed-in account is open or closing. */
sealed interface AccountDeletion {
    /**
     * An account in use.
     * @property signedInRecently true when the last log-in is fresh enough to close the account.
     * @property deletionDays how many days a closed account waits before it is deleted for good.
     */
    data class Open(val signedInRecently: Boolean, val deletionDays: Int) : AccountDeletion

    /**
     * A closed account, hidden from everyone until [deleteAfter], when it is deleted for good.
     * @property isUnused true when it closed because nobody used it, not because the member asked.
     */
    data class Closing(val deleteAfter: Instant, val isUnused: Boolean) : AccountDeletion
}

/** What my_account_deletion() and request_account_deletion() answer. */
@Serializable
private data class DeletionAnswer(
    val state: String = "",
    @SerialName("signed_in_recently") val signedInRecently: Boolean = false,
    @SerialName("deletion_days") val deletionDays: Int = USUAL_DELETION_DAYS,
    @SerialName("delete_after") val deleteAfter: Instant? = null,
    val reason: String = "",
)

/** Reads and changes whether the account is closing. */
class AccountDeletionRepository(private val calls: DatabaseCalls) {
    /** The account's state now. */
    suspend fun state(): DataResult<AccountDeletion> =
        calls.call(MyAccountDeletionRpc.NAME, null, DeletionAnswer.serializer()).map { answer ->
            val deleteAfter = answer.deleteAfter
            if (answer.state == "closing" && deleteAfter != null) {
                AccountDeletion.Closing(deleteAfter, isUnused = answer.reason == "unused")
            } else {
                AccountDeletion.Open(answer.signedInRecently, answer.deletionDays)
            }
        }

    /**
     * Closes the account now.
     * @return when it is deleted for good. Refused with [SIGN_IN_AGAIN_HINT] means the last
     *   log-in is too long ago.
     */
    suspend fun request(): DataResult<Instant> {
        val answer = calls.call(RequestAccountDeletionRpc.NAME, null, DeletionAnswer.serializer())
        return when (answer) {
            is DataResult.Failure -> answer
            is DataResult.Success ->
                answer.value.deleteAfter?.let { DataResult.Success(it) } ?: DataResult.Failure(DataProblem.Unknown)
        }
    }

    /** Keeps the account: it opens again with everything in it. */
    suspend fun cancel(): DataResult<Unit> =
        calls.call(CancelAccountDeletionRpc.NAME, null, JsonElement.serializer()).map { }
}
