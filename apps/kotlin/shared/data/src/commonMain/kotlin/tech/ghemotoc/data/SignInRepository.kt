/*
 * Signing in, with the website's rules (APPS-2f, APPS-3c).
 * Who calls it: the Log in screens and the app's start, through GhemotocBackend.signIn.
 * What it calls next: AuthCalls for the sign-in itself, and the database functions
 * sign_in_pause_until(), record_sign_in_failure(), clear_my_sign_in_failures() and my_app_access().
 *
 * The same steps as src/features/auth/api/signIn.ts on the website, plus one: staff accounts never
 * use an app (Robert, 1 Dec 2026), so every sign-in ends by asking my_app_access(), and an account
 * that belongs on the website is signed out again. The database refuses staff actions from an app
 * anyway; this only stops a confusing half-signed-in app.
 */
package tech.ghemotoc.data

import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.nullable
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.database.ClearMySignInFailuresRpc
import tech.ghemotoc.core.database.MyAppAccessRpc
import tech.ghemotoc.core.database.RecordSignInFailureRpc
import tech.ghemotoc.core.database.SignInPauseUntilRpc
import kotlin.time.Instant

/** The website page a reset link opens (src/features/auth/lib/passwordRecovery.ts). */
private const val RESET_PASSWORD_PATH = "/reset-password"

/** Supabase Auth's codes for "too many emails or tries for now". */
internal val rateLimitCodes = setOf("over_request_rate_limit", "over_email_send_rate_limit")

/** Supabase Auth's codes for a six-digit code it doesn't take. */
private val refusedCodeCodes = setOf("otp_expired", "invalid_credentials", "otp_disabled")

/** What an account may do in the apps, from my_app_access(). */
enum class AppAccess {
    /** A member: show Home. */
    Member,

    /** A Google or Apple account that still needs a username and date of birth: show Join. */
    NotJoined,

    /** An account that works on the website only: it is signed out again. */
    WebsiteOnly,
}

/** How a try at signing in ended. Each one has its own words on the Log in screen. */
sealed interface SignInResult {
    /** Signed in. */
    data object SignedIn : SignInResult

    /** Signed in with Google or Apple, but the account hasn't joined yet: show Join. */
    data object NeedsToJoin : SignInResult

    /** This account works on the website only, and is signed out again. */
    data object WebsiteOnly : SignInResult

    /** Google's or Apple's page was closed: nothing changed, and nothing needs saying. */
    data object Cancelled : SignInResult

    /** The Google or Apple email address has an account already, which logs in its own way. */
    data object HasAccountAlready : SignInResult

    /** The email address and password, or the code, don't match. */
    data object WrongDetails : SignInResult

    /** The code was sent longer ago than it lasts: offer a new one. */
    data object ExpiredCode : SignInResult

    /** Too many wrong tries for this address: wait until [until]. */
    data class Paused(val until: Instant) : SignInResult

    /** The confirmation email hasn't been opened yet. */
    data object EmailNotConfirmed : SignInResult

    /** Too many tries from this connection: wait a little. */
    data object TooManyTries : SignInResult

    /** The account is closed or suspended by moderation. */
    data object Banned : SignInResult

    /** Something else went wrong, such as no connection. */
    data class Failed(val problem: DataProblem) : SignInResult
}

/** How asking for an email ended. It never says whether the address has an account. */
sealed interface SendEmailResult {
    /** Sent, if there is an account with this address. */
    data object Sent : SendEmailResult

    /** Too many emails for now: wait a little. */
    data object TooManyTries : SendEmailResult

    /** Nothing could be sent, such as no connection. */
    data class Failed(val problem: DataProblem) : SendEmailResult
}

/** Signs members in. */
class SignInRepository(private val auth: AuthCalls, private val calls: DatabaseCalls) {
    /** Signs in with an email address and password. */
    suspend fun withPassword(email: String, password: String): SignInResult {
        val address = email.trim()
        return tryUnlessPaused(address, isCodeExpired = false) { auth.signInWithPassword(address, password) }
            .orCheckAccess()
    }

    /** Emails a six-digit log-in code to an existing account. */
    suspend fun sendCode(email: String): SendEmailResult =
        sendEmailResultOf(auth.sendCode(email.trim(), signUpData = null))

    /**
     * Signs in with the emailed [code].
     * @param isCodeExpired true when the screen sent the code longer ago than it lasts, so a
     *   refused code reads "expired" and doesn't count as a wrong try.
     */
    suspend fun withCode(email: String, code: String, isCodeExpired: Boolean): SignInResult {
        val address = email.trim()
        return tryUnlessPaused(address, isCodeExpired) { auth.signInWithCode(address, code.trim()) }.orCheckAccess()
    }

    /**
     * Logs the signed-in member in again with their password, to confirm a step such as closing
     * the account. The member stays signed in whatever the answer is.
     */
    suspend fun confirmWithPassword(password: String): SignInResult {
        val address = auth.signedInEmail() ?: return SignInResult.Failed(DataProblem.SignedOut)
        return tryUnlessPaused(address, isCodeExpired = false) { auth.signInWithPassword(address, password) }
    }

    /** Emails the signed-in member a code to confirm with, for an account without a password. */
    suspend fun sendConfirmingCode(): SendEmailResult {
        val address = auth.signedInEmail() ?: return SendEmailResult.Failed(DataProblem.SignedOut)
        return sendCode(address)
    }

    /** Logs the signed-in member in again with the emailed [code]; see [withCode]. */
    suspend fun confirmWithCode(code: String, isCodeExpired: Boolean): SignInResult {
        val address = auth.signedInEmail() ?: return SignInResult.Failed(DataProblem.SignedOut)
        return tryUnlessPaused(address, isCodeExpired) { auth.signInWithCode(address, code.trim()) }
    }

    /** Emails a link to set a new password on the website. */
    suspend fun sendResetLink(email: String): SendEmailResult =
        sendEmailResultOf(auth.sendResetLink(email.trim(), GhemotocBrand.siteUrl + RESET_PASSWORD_PATH))

    /** The address of [company]'s sign-in page, for the phone's browser sheet. */
    suspend fun companyPage(company: SignInCompany): String = auth.companyPage(company)

    /**
     * Signs in with what the company's page came back with.
     * @param returnAddress the whole address, or null when the sheet was closed.
     */
    suspend fun withCompanyReturn(returnAddress: String?): SignInResult {
        val companyReturn = returnAddress?.let(::companyReturnFrom) ?: CompanyReturn.Cancelled
        return when (companyReturn) {
            CompanyReturn.Cancelled -> SignInResult.Cancelled
            CompanyReturn.HasAccount -> SignInResult.HasAccountAlready
            CompanyReturn.Failed -> SignInResult.Failed(DataProblem.Unknown)
            is CompanyReturn.Code -> when (val answer = auth.signInWithCompanyCode(companyReturn.code)) {
                AuthAnswer.Done -> resultForAccess()
                is AuthAnswer.Refused -> resultForRefusal(answer)
                is AuthAnswer.Failed -> SignInResult.Failed(answer.problem)
            }
        }
    }

    /**
     * Asks what the signed-in account may do here, and signs a website-only account out.
     * The app calls it at start with a saved session. A failure (such as no connection) changes
     * nothing: a member can open the app on a train.
     */
    suspend fun checkAccess(): DataResult<AppAccess> {
        val access = when (val answer = calls.call(MyAppAccessRpc.NAME, null, MyAppAccessRpc.result)) {
            is DataResult.Failure -> return answer
            is DataResult.Success -> accessFrom(answer.value)
        }
        // A word this version doesn't know means the app is older than the database.
        if (access == null) return DataResult.Failure(DataProblem.Unknown)
        if (access == AppAccess.WebsiteOnly) auth.signOutHere()
        return DataResult.Success(access)
    }

    /** One try with a password or code: the pause first, then the try, then the count of wrong ones. */
    private suspend fun tryUnlessPaused(
        address: String,
        isCodeExpired: Boolean,
        signIn: suspend () -> AuthAnswer,
    ): SignInResult {
        // Step 1: a running pause stops the try before it reaches the sign-in service.
        val emailHash = hashEmail(address)
        val pauseArgs = SignInPauseUntilRpc.Args(emailHash)
        when (val pause = readPause(SignInPauseUntilRpc.NAME, pauseArgs, SignInPauseUntilRpc.Args.serializer())) {
            is DataResult.Failure -> return SignInResult.Failed(pause.problem)
            is DataResult.Success -> pause.value?.let { return SignInResult.Paused(it) }
        }
        // Step 2: the try itself.
        return when (val answer = signIn()) {
            AuthAnswer.Done -> {
                // Step 3: signed in, so the wrong tries are forgotten. A failure here changes nothing.
                calls.call(ClearMySignInFailuresRpc.NAME, null, ClearMySignInFailuresRpc.result)
                SignInResult.SignedIn
            }
            is AuthAnswer.Failed -> SignInResult.Failed(answer.problem)
            is AuthAnswer.Refused -> when {
                answer.code !in refusedCodeCodes -> resultForRefusal(answer)
                isCodeExpired -> SignInResult.ExpiredCode
                else -> recordWrongTry(emailHash)
            }
        }
    }

    /** Counts a wrong try; the database answers with a pause after too many. */
    private suspend fun recordWrongTry(emailHash: String): SignInResult {
        val args = RecordSignInFailureRpc.Args(emailHash)
        val pause = readPause(RecordSignInFailureRpc.NAME, args, RecordSignInFailureRpc.Args.serializer())
        return when (pause) {
            is DataResult.Failure -> SignInResult.Failed(pause.problem)
            is DataResult.Success -> pause.value?.let { SignInResult.Paused(it) } ?: SignInResult.WrongDetails
        }
    }

    /** Calls a function that answers when a pause ends, or null when there is none. */
    private suspend fun <A> readPause(name: String, args: A, argsSerializer: KSerializer<A>): DataResult<Instant?> {
        // The generated type says String, but both functions answer null when nothing is paused.
        return calls.call(name, args, argsSerializer, SignInPauseUntilRpc.result.nullable)
            .map { until -> until?.let { Instant.parse(it) } }
    }

    /** A finished sign-in still has to pass [resultForAccess]; any other result stays as it is. */
    private suspend fun SignInResult.orCheckAccess(): SignInResult =
        if (this == SignInResult.SignedIn) resultForAccess() else this

    /** The last step of every sign-in. Without a clear answer the account is signed out again. */
    private suspend fun resultForAccess(): SignInResult =
        when (val access = checkAccess()) {
            is DataResult.Failure -> {
                auth.signOutHere()
                SignInResult.Failed(access.problem)
            }
            is DataResult.Success -> when (access.value) {
                AppAccess.Member -> SignInResult.SignedIn
                AppAccess.NotJoined -> SignInResult.NeedsToJoin
                AppAccess.WebsiteOnly -> SignInResult.WebsiteOnly
            }
        }
}

/** The access my_app_access() named, or null for a word this version doesn't know. */
private fun accessFrom(word: String): AppAccess? =
    when (word) {
        "member" -> AppAccess.Member
        "not_joined" -> AppAccess.NotJoined
        "website_only" -> AppAccess.WebsiteOnly
        else -> null
    }

/** The result for a refusal that isn't about a wrong password or code. */
private fun resultForRefusal(refusal: AuthAnswer.Refused): SignInResult =
    when (refusal.code) {
        "email_not_confirmed" -> SignInResult.EmailNotConfirmed
        "user_banned" -> SignInResult.Banned
        in rateLimitCodes -> SignInResult.TooManyTries
        else -> SignInResult.Failed(refusal.problem)
    }

/** The result of asking for an email. Any other refusal, such as "no such account", reads as sent. */
private fun sendEmailResultOf(answer: AuthAnswer): SendEmailResult =
    when (answer) {
        AuthAnswer.Done -> SendEmailResult.Sent
        is AuthAnswer.Failed -> SendEmailResult.Failed(answer.problem)
        is AuthAnswer.Refused ->
            if (answer.code in rateLimitCodes) SendEmailResult.TooManyTries else SendEmailResult.Sent
    }
