/*
 * Whether the member can write now, and if not, the one reason to show (S1-E16-13).
 * Who calls it: the Write tab, through GhemotocBackend.writeAccess.
 * What it calls next: the member's own answers: my_app_access(), my_waitlist(), my_finish_account(),
 * my_sanctions(), my_age_check(), my_parental_consent(), the username and the terms that wait for a yes.
 *
 * It only explains. The database decides: every save asks is_active_member() again.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.serialization.KSerializer
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.ListSerializer
import tech.ghemotoc.core.database.MyAgeCheckRpc
import tech.ghemotoc.core.database.MyAppAccessRpc
import tech.ghemotoc.core.database.MyParentalConsentRpc
import tech.ghemotoc.core.database.MySanctionsRpc
import tech.ghemotoc.core.database.MyWaitlistRpc

/** Why writing is off. */
sealed interface WritingOff {
    /** The email isn't confirmed, or the date of birth is missing. */
    data object AccountUnfinished : WritingOff

    /** A moderator suspended the account. @property until when it ends (ISO 8601), or null. */
    data class Suspended(val until: String?) : WritingOff

    /** A staff account reads only (Robert, 1 Dec 2026). */
    data object ReadOnlyAccount : WritingOff

    /** Waiting for a place. */
    data object OnWaitingList : WritingOff

    /** The law of the country asks for an age check first. */
    data object AgeCheckNeeded : WritingOff

    /** A parent or guardian has to agree first. */
    data object ParentNeeded : WritingOff

    /** No username yet. */
    data object UsernameMissing : WritingOff

    /** The terms changed and wait for a yes. @property updates what changed. */
    data class TermsToAccept(val updates: List<LegalUpdate>) : WritingOff
}

/** A suspension, in the database's word; a ban signs the member out, so it counts the same here. */
private val stoppingSanctions = setOf("suspension", "ban")

@Serializable
private data class WaitlistAnswer(val waiting: Boolean = false)

@Serializable
private data class SanctionRow(val kind: String, @SerialName("ends_at") val endsAt: String? = null)

@Serializable
private data class AgeCheckAnswer(@SerialName("needs_check") val needsCheck: Boolean = false)

/** @property graceUntil while this lies ahead, writing still works. */
@Serializable
private data class ParentAnswer(
    @SerialName("needs_consent") val needsConsent: Boolean = false,
    @SerialName("grace_until") val graceUntil: String? = null,
)

@Serializable
private data class HandleRow(val handle: String? = null)

/** Asks why writing is off. */
class WriteAccessRepository(
    private val calls: DatabaseCalls,
    private val tables: TableReads,
    private val legalUpdates: LegalUpdateRepository = LegalUpdateRepository(calls),
    private val finishAccount: FinishAccountRepository = FinishAccountRepository(calls),
) {
    /**
     * The reason to show, in the order of the database's account_state(), or null when nothing says
     * no. A question that couldn't be answered counts as "nothing": the save itself still tells.
     */
    suspend fun reason(): WritingOff? = coroutineScope {
        // Side by side, because the page waits for the slowest one only.
        val finish = async { (finishAccount.read() as? DataResult.Success)?.value }
        val sanctions = async { ask(MySanctionsRpc.NAME, ListSerializer(SanctionRow.serializer())) }
        val access = async { ask(MyAppAccessRpc.NAME, MyAppAccessRpc.result) }
        val waitlist = async { ask(MyWaitlistRpc.NAME, WaitlistAnswer.serializer()) }
        val ageCheck = async { ask(MyAgeCheckRpc.NAME, AgeCheckAnswer.serializer()) }
        val parent = async { ask(MyParentalConsentRpc.NAME, ParentAnswer.serializer()) }
        val hasNoName = async { hasNoUsername() }
        val updates = async { (legalUpdates.waiting() as? DataResult.Success)?.value.orEmpty() }

        val account = finish.await()
        val sanction = sanctions.await()?.firstOrNull { it.kind in stoppingSanctions }
        when {
            account?.needsEmail == true -> WritingOff.AccountUnfinished
            sanction != null -> WritingOff.Suspended(sanction.endsAt)
            access.await() == "website_only" -> WritingOff.ReadOnlyAccount
            waitlist.await()?.waiting == true -> WritingOff.OnWaitingList
            account?.needsBirthDate == true -> WritingOff.AccountUnfinished
            ageCheck.await()?.needsCheck == true -> WritingOff.AgeCheckNeeded
            parent.await()?.let { it.needsConsent && it.graceUntil == null } == true -> WritingOff.ParentNeeded
            hasNoName.await() -> WritingOff.UsernameMissing
            updates.await().isNotEmpty() -> WritingOff.TermsToAccept(updates.await())
            else -> null
        }
    }

    /** The answer of a function that takes nothing, or null when it couldn't be had. */
    private suspend fun <R> ask(name: String, result: KSerializer<R>): R? =
        (calls.call(name, null, result) as? DataResult.Success)?.value

    /** Whether the member's own row is there without a username. */
    private suspend fun hasNoUsername(): Boolean {
        val rows = tables.rows("profiles", "handle", HandleRow.serializer())
        return (rows as? DataResult.Success)?.value?.firstOrNull()?.let { it.handle == null } == true
    }
}
