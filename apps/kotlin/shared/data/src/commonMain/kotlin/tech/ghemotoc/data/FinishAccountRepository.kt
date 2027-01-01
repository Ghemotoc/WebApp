/*
 * What an account still owes before its member can post: the date of birth and a confirmed email
 * (S1-E16-37; on the website src/features/finish-account/, story DOB-1b).
 * Who calls it: FinishAccountModel and Home, through GhemotocBackend.finishAccount.
 * What it calls next: my_finish_account() and set_my_birth_date().
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import tech.ghemotoc.core.database.MyFinishAccountRpc
import tech.ghemotoc.core.database.SetMyBirthDateRpc
import tech.ghemotoc.core.rules.CalendarDay
import tech.ghemotoc.core.rules.isoDay

/** What is still missing. @property email the member's own address, for "Link sent to …". */
@Serializable
data class AccountGaps(
    @SerialName("needs_birth_date") val needsBirthDate: Boolean = false,
    @SerialName("needs_email") val needsEmail: Boolean = false,
    val email: String = "",
) {
    /** True while something is missing. */
    val isOpen: Boolean get() = needsBirthDate || needsEmail

    // Written by hand so a log can never hold the address (rule 12).
    override fun toString(): String = "AccountGaps(needsBirthDate=$needsBirthDate, needsEmail=$needsEmail)"
}

/** Why the date wasn't saved. */
enum class BirthDateRefusal(internal val hint: String?) {
    /** There is one already; support corrects it. */
    AlreadySet("already_set"),

    /** The day doesn't exist or is still to come. */
    NotAPastDay("not_a_past_day"),

    /** Another year than the one given at joining. */
    OtherYear("birth_year_fixed"),

    /** No answer, or one without a reason. */
    Failed(null),
}

/** Reads what is missing and saves the date. */
class FinishAccountRepository internal constructor(private val calls: DatabaseCalls) {
    /** What the account still owes. */
    suspend fun read(): DataResult<AccountGaps> = calls.call(MyFinishAccountRpc.NAME, null, AccountGaps.serializer())

    /** Saves the date of birth, which works once. @return null when it is saved, or why it isn't. */
    suspend fun saveBirthDate(day: CalendarDay): BirthDateRefusal? {
        val args = SetMyBirthDateRpc.Args(isoDay(day))
        val answer = calls.call(SetMyBirthDateRpc.NAME, args, SetMyBirthDateRpc.Args.serializer(), SetMyBirthDateRpc.result)
        val failure = answer as? DataResult.Failure ?: return null
        return BirthDateRefusal.entries.firstOrNull { it.hint != null && it.hint == failure.hint } ?: BirthDateRefusal.Failed
    }
}
