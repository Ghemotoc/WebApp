/*
 * Joining, with the website's rules (APPS-3c).
 * Who calls it: the Join screens, through GhemotocBackend.signUp.
 * What it calls next: AuthCalls and the database functions email_domain_allowed(),
 * finish_social_sign_up() and cancel_social_sign_up().
 *
 * The rules (age, country, username, terms) live in the database's sign-up trigger; this file only
 * sends the answers under the names the trigger reads, as src/features/auth/api/signUp.ts does.
 * An app sends no sketch and no waiting-list answers: both belong to the website's own pages.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonObject
import tech.ghemotoc.core.database.CancelSocialSignUpRpc
import tech.ghemotoc.core.database.CheckHandleRpc
import tech.ghemotoc.core.database.EmailDomainAllowedRpc
import tech.ghemotoc.core.database.FinishSocialSignUpRpc
import tech.ghemotoc.core.rules.CalendarDay
import tech.ghemotoc.core.rules.isoDay

/**
 * What a person gives and agrees to when joining.
 * @property birthDate from readBirthDate(); the member reads it back only to themselves.
 * @property termsVersionId the terms version the screen showed.
 * @property privacyVersionId the privacy notice version the screen showed.
 * @property locale the interface language, kept for the account's emails.
 * @property inviteCode the code from an invite or class link, or null.
 */
data class JoinAnswers(
    val handle: String,
    val birthDate: CalendarDay,
    val termsVersionId: String,
    val privacyVersionId: String,
    val locale: String,
    val inviteCode: String? = null,
)

/** The sign-up data under the names the database's sign-up trigger reads. */
@Serializable
internal data class SignUpData(
    @SerialName("birth_date") val birthDate: String,
    @SerialName("invite_code") val inviteCode: String?,
    @SerialName("accepted_terms_version_id") val termsVersionId: String,
    @SerialName("accepted_privacy_version_id") val privacyVersionId: String,
    @SerialName("locale") val locale: String,
    @SerialName("handle") val handle: String,
    @SerialName("signup_context") val countryToken: String?,
    @SerialName("signup_region") val regionToken: String?,
    @SerialName("signup_ip") val connectionToken: String?,
)

/** How joining ended. */
sealed interface JoinResult {
    /** The account exists and an email is on its way: ask for the code, or to open the email. */
    data object EmailSent : JoinResult

    /** A Google or Apple account has joined: show Home. */
    data object Joined : JoinResult

    /** One of the joining rules said no. */
    data class RefusedBy(val rule: JoinRule) : JoinResult

    /** A throwaway email address. */
    data object ThrowawayEmail : JoinResult

    /** The password is too easy to guess. */
    data object WeakPassword : JoinResult

    /** The password is in a known data leak: ask for another one. */
    data object LeakedPassword : JoinResult

    /** Too many tries for now: wait a little. */
    data object TooManyTries : JoinResult

    /** Something else went wrong, such as no connection. */
    data class Failed(val problem: DataProblem) : JoinResult
}

/** The rule that refused (sign_up_rule_of() in the database). */
enum class JoinRule {
    Age,

    /** A country where joining waits for the age check. */
    AgeCheckCountry,
    Country,
    Username,
    Invite,
    Terms,

    /** The service didn't say which: ask to check every answer. */
    Unnamed,
}

/** What check_handle() says about a username. @property word the database's word for it. */
enum class UsernameAnswer(val word: String) {
    Free("ok"),
    TooShort("too_short"),
    TooLong("too_long"),
    InvisibleCharacters("invisible_characters"),
    Spaces("spaces"),
    LooksOfficial("looks_like_staff"),
    Reserved("reserved"),
    NotAllowed("not_allowed"),
    Taken("taken"),
}

/** Makes accounts. */
class SignUpRepository(
    private val auth: AuthCalls,
    private val calls: DatabaseCalls,
    private val connection: ConnectionSource,
    private val leakedHashes: LeakedHashSource,
) {
    /** Whether [candidate] can be someone's username; joining checks it again. */
    suspend fun checkUsername(candidate: String): DataResult<UsernameAnswer> {
        val args = CheckHandleRpc.Args(candidate.trim())
        val answer = calls.call(CheckHandleRpc.NAME, args, CheckHandleRpc.Args.serializer(), CheckHandleRpc.result)
        return when (answer) {
            is DataResult.Failure -> answer
            is DataResult.Success -> {
                val known = UsernameAnswer.entries.firstOrNull { it.word == answer.value }
                // A word this version doesn't know means the app is older than the database.
                if (known == null) DataResult.Failure(DataProblem.Unknown) else DataResult.Success(known)
            }
        }
    }

    /** Joins with an email address and password; the email asks to confirm the address. */
    suspend fun withPassword(email: String, password: String, answers: JoinAnswers): JoinResult {
        // A leaked password never makes an account, on the website and here alike (S1-E2-01).
        if (leakedHashes.hasLeaked(password)) return JoinResult.LeakedPassword
        return joinByEmail(email.trim(), answers) { address, data ->
            auth.signUpWithPassword(address, password, data)
        }
    }

    /** Joins with an email address and no password; the email holds a six-digit code. */
    suspend fun withCode(email: String, answers: JoinAnswers): JoinResult =
        joinByEmail(email.trim(), answers) { address, data -> auth.sendCode(address, data) }

    /** Finishes a Google or Apple account after SignInResult.NeedsToJoin. */
    suspend fun finishWithCompany(answers: JoinAnswers): JoinResult {
        val args = FinishSocialSignUpRpc.Args(signUpData(answers))
        val answer = calls.call(
            FinishSocialSignUpRpc.NAME,
            args,
            FinishSocialSignUpRpc.Args.serializer(),
            FinishAnswer.serializer(),
        )
        return when (answer) {
            is DataResult.Failure -> JoinResult.Failed(answer.problem)
            // "finished" means this account had already joined, perhaps on another device.
            is DataResult.Success -> when (answer.value.outcome) {
                "ok", "finished" -> JoinResult.Joined
                else -> JoinResult.RefusedBy(ruleFrom(answer.value.rule))
            }
        }
    }

    /** Drops a Google or Apple account that decided not to join, and signs it out. */
    suspend fun cancelWithCompany(): DataResult<Unit> {
        val answer = calls.call(CancelSocialSignUpRpc.NAME, null, CancelSocialSignUpRpc.result)
        if (answer is DataResult.Success) auth.signOutHere()
        return answer
    }

    /** The address of the Google or Apple account that is joining, or null when nobody is signed in. */
    fun signedInEmail(): String? = auth.signedInEmail()

    /** Emails the confirmation again. */
    suspend fun resendConfirmation(email: String): SendEmailResult =
        when (val answer = auth.resendConfirmation(email.trim())) {
            AuthAnswer.Done -> SendEmailResult.Sent
            is AuthAnswer.Failed -> SendEmailResult.Failed(answer.problem)
            is AuthAnswer.Refused ->
                if (answer.code in rateLimitCodes) {
                    SendEmailResult.TooManyTries
                } else {
                    SendEmailResult.Failed(answer.problem)
                }
        }

    /** The shared steps of joining by email. */
    private suspend fun joinByEmail(
        address: String,
        answers: JoinAnswers,
        join: suspend (address: String, data: JsonObject) -> AuthAnswer,
    ): JoinResult {
        // Step 1: say plainly that a throwaway address can't join. When the question itself fails,
        // carry on: the trigger refuses the address anyway.
        val isAllowed = calls.call(
            EmailDomainAllowedRpc.NAME,
            EmailDomainAllowedRpc.Args(address),
            EmailDomainAllowedRpc.Args.serializer(),
            EmailDomainAllowedRpc.result,
        )
        if (isAllowed == DataResult.Success(false)) return JoinResult.ThrowawayEmail
        // Step 2: make the account; the trigger checks every rule.
        return when (val answer = join(address, signUpData(answers))) {
            AuthAnswer.Done -> JoinResult.EmailSent
            is AuthAnswer.Failed -> JoinResult.Failed(answer.problem)
            is AuthAnswer.Refused -> when (answer.code) {
                "weak_password" -> JoinResult.WeakPassword
                in rateLimitCodes -> JoinResult.TooManyTries
                // "Database error saving new user" and the rest: the trigger refused, unnamed.
                else -> JoinResult.RefusedBy(JoinRule.Unnamed)
            }
        }
    }

    /** The answers as the trigger reads them, with the signed country, and province or state, of this connection. */
    private suspend fun signUpData(answers: JoinAnswers): JsonObject {
        val from = connection.read()
        val data = SignUpData(
            birthDate = isoDay(answers.birthDate),
            inviteCode = answers.inviteCode,
            termsVersionId = answers.termsVersionId,
            privacyVersionId = answers.privacyVersionId,
            locale = answers.locale,
            handle = answers.handle.trim(),
            countryToken = from.token,
            regionToken = from.regionToken,
            connectionToken = from.ipToken,
        )
        return DataJson.encodeToJsonElement(SignUpData.serializer(), data).jsonObject
    }
}

/** What finish_social_sign_up() answers. */
@Serializable
private data class FinishAnswer(val outcome: String, val rule: String? = null)

/** The rule behind a refusal, from the database's word for it. */
private fun ruleFrom(word: String?): JoinRule =
    when (word) {
        "age" -> JoinRule.Age
        "age_check_country" -> JoinRule.AgeCheckCountry
        "market" -> JoinRule.Country
        "username" -> JoinRule.Username
        "invite" -> JoinRule.Invite
        "terms" -> JoinRule.Terms
        else -> JoinRule.Unnamed
    }
