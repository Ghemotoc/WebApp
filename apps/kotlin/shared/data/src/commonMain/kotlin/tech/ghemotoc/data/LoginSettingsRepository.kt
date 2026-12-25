/*
 * How the member logs in, where they are logged in, and changing the email address (S1-E16-22;
 * stories S1-E2-05 and S1-E2-09 on the website).
 * Who calls it: Settings › Email and sign-in and its Change email page.
 * What it calls next: my_login_methods(), list_my_sessions(), end_my_session() and AuthCalls.
 *
 * An email address is personal data: nothing here is logged (CLAUDE.md rule 12).
 */
package tech.ghemotoc.data

import kotlin.time.Instant
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonElement
import tech.ghemotoc.core.database.EndMySessionRpc
import tech.ghemotoc.core.database.ListMySessionsRpc
import tech.ghemotoc.core.database.MyLoginMethodsRpc

/**
 * The account's address, and the new one while a change waits for its two codes.
 * @property pending null when no change is waiting.
 */
data class AccountEmails(val current: String?, val pending: String?) {
    // Written by hand so a crash report can never hold an address (rule 12).
    override fun toString(): String = "AccountEmails(hasPending=${pending != null})"
}

/**
 * The ways this account can log in.
 * @property providers the companies connected, such as "google".
 */
data class LoginMethods(val hasPassword: Boolean, val providers: Set<String>, val passkeys: Int)

/** One place the account is logged in. @property userAgent what it says it is, or empty. */
data class LoggedInDevice(val sessionId: String, val userAgent: String, val isThisOne: Boolean, val lastActiveAt: Instant?)

/** Everything the page shows. @property devices this phone first, then the latest used. */
data class LoginSettings(val emails: AccountEmails, val methods: LoginMethods, val devices: List<LoggedInDevice>)

/** How asking for a new address ended. */
sealed interface EmailChangeResult {
    /** Both addresses got a code. */
    data object CodesSent : EmailChangeResult

    /** It is the address the account has already. */
    data object SameAddress : EmailChangeResult

    /** It isn't an email address. */
    data object InvalidAddress : EmailChangeResult

    /** Another account uses it. */
    data object AddressInUse : EmailChangeResult

    /** Too many emails for now. */
    data object TooManyTries : EmailChangeResult

    /** Nothing was sent, such as with no connection. */
    data class Failed(val problem: DataProblem) : EmailChangeResult
}

/** How checking one of the two codes ended. */
enum class EmailCodeResult { Right, Wrong, TooManyTries, Failed }

/** The answer of my_login_methods(). */
@Serializable
private data class LoginMethodsAnswer(
    val outcome: String,
    @SerialName("has_password") val hasPassword: Boolean = false,
    val providers: List<String> = emptyList(),
    val passkeys: List<JsonElement> = emptyList(),
)

/** Supabase Auth's codes for an address it doesn't take. */
private val invalidAddressCodes = setOf("email_address_invalid", "validation_failed")
private val addressInUseCodes = setOf("email_exists", "user_already_exists")

/** Reads and changes them. */
class LoginSettingsRepository(private val auth: AuthCalls, private val calls: DatabaseCalls) {
    /** Everything the page shows; a failure when any part of it can't be read. */
    suspend fun read(): DataResult<LoginSettings> {
        val emails = when (val answer = emails()) {
            is DataResult.Failure -> return answer
            is DataResult.Success -> answer.value
        }
        val methods = when (val answer = methods()) {
            is DataResult.Failure -> return answer
            is DataResult.Success -> answer.value
        }
        return devices().map { devices -> LoginSettings(emails, methods, devices) }
    }

    /** The address now, from the sign-in service, so a change finished on another device shows too. */
    suspend fun emails(): DataResult<AccountEmails> = auth.accountEmails()

    /** Logs one other device out. */
    suspend fun logOut(device: LoggedInDevice): DataResult<Unit> {
        val args = EndMySessionRpc.Args(device.sessionId)
        // "false" means the session had ended already, which is what was asked for.
        return calls.call(EndMySessionRpc.NAME, args, EndMySessionRpc.Args.serializer(), EndMySessionRpc.result).map { }
    }

    /** Logs every other device out; this phone stays in. */
    suspend fun logOutOthers(): DataResult<Unit> = when (val answer = auth.signOutElsewhere()) {
        AuthAnswer.Done -> DataResult.Success(Unit)
        is AuthAnswer.Refused -> DataResult.Failure(answer.problem)
        is AuthAnswer.Failed -> DataResult.Failure(answer.problem)
    }

    /** Asks for [newEmail]: a code goes to the old address and one to the new. */
    suspend fun changeEmail(currentEmail: String?, newEmail: String): EmailChangeResult {
        // Compared without case or spaces, as the sign-in service keeps them.
        val address = newEmail.trim().lowercase()
        if (address == currentEmail?.lowercase()) return EmailChangeResult.SameAddress
        return when (val answer = auth.changeEmail(address)) {
            AuthAnswer.Done -> EmailChangeResult.CodesSent
            is AuthAnswer.Failed -> EmailChangeResult.Failed(answer.problem)
            is AuthAnswer.Refused -> when (answer.code) {
                in invalidAddressCodes -> EmailChangeResult.InvalidAddress
                in addressInUseCodes -> EmailChangeResult.AddressInUse
                in rateLimitCodes -> EmailChangeResult.TooManyTries
                else -> EmailChangeResult.Failed(answer.problem)
            }
        }
    }

    /** Checks the [code] sent to [address]; the address changes once both codes are right. */
    suspend fun confirmEmail(address: String, code: String): EmailCodeResult =
        when (val answer = auth.confirmEmailChange(address, code)) {
            AuthAnswer.Done -> EmailCodeResult.Right
            is AuthAnswer.Failed -> EmailCodeResult.Failed
            is AuthAnswer.Refused -> if (answer.code in rateLimitCodes) EmailCodeResult.TooManyTries else EmailCodeResult.Wrong
        }

    private suspend fun methods(): DataResult<LoginMethods> {
        val answer = when (val result = calls.call(MyLoginMethodsRpc.NAME, null, LoginMethodsAnswer.serializer())) {
            is DataResult.Failure -> return result
            is DataResult.Success -> result.value
        }
        if (answer.outcome != "ok") return DataResult.Failure(DataProblem.SignedOut)
        return DataResult.Success(LoginMethods(answer.hasPassword, answer.providers.toSet(), answer.passkeys.size))
    }

    private suspend fun devices(): DataResult<List<LoggedInDevice>> =
        calls.call(ListMySessionsRpc.NAME, null, ListMySessionsRpc.result).map { rows ->
            rows.mapNotNull { row ->
                row.sessionId?.let { id ->
                    val lastActive = row.lastActiveAt?.let(Instant::parseOrNull)
                    LoggedInDevice(id, row.userAgent.orEmpty(), row.isCurrent == true, lastActive)
                }
            }.sortedWith(compareByDescending<LoggedInDevice> { it.isThisOne }.thenByDescending { it.lastActiveAt })
        }
}
