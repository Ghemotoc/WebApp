/*
 * One way to reach the sign-in service from the apps (APPS-2f, APPS-3c).
 * Who calls it: SignInRepository and SignUpRepository.
 * What it calls next: SupabaseAuthCalls in the app, or a fake in tests.
 *
 * Like DatabaseCalls, the rules depend on this interface and never on supabase-kt, so every
 * outcome (a wrong password, a pause, a refused date of birth) is tested without a network.
 */
package tech.ghemotoc.data

import kotlinx.serialization.json.JsonObject

/** The companies people can continue with (Robert, 1 Dec 2026), in the order board H05 draws them. */
enum class SignInCompany { Google, Apple }

/** What the sign-in service answered. */
sealed interface AuthAnswer {
    /** It did what was asked. */
    data object Done : AuthAnswer

    /**
     * It said no.
     * @property code Supabase Auth's own error code, such as "invalid_credentials".
     * @property problem the plain problem to show when the caller has no words for [code].
     */
    data class Refused(val code: String, val problem: DataProblem) : AuthAnswer

    /** No usable answer: no connection, or the server broke. */
    data class Failed(val problem: DataProblem) : AuthAnswer
}

/** The calls to the sign-in service. None of them throws for a refused or failed call. */
interface AuthCalls {
    /** Signs in with an email address and password. */
    suspend fun signInWithPassword(email: String, password: String): AuthAnswer

    /**
     * Emails a six-digit code (the email also holds a link to the website).
     * @param signUpData the answers for a new account, or null to email existing accounts only.
     */
    suspend fun sendCode(email: String, signUpData: JsonObject?): AuthAnswer

    /** Signs in with the code from the email. */
    suspend fun signInWithCode(email: String, code: String): AuthAnswer

    /** Emails a link that opens [returnAddress] on the website, where a new password is set. */
    suspend fun sendResetLink(email: String, returnAddress: String): AuthAnswer

    /** Makes an account with a password; a confirmation email follows. */
    suspend fun signUpWithPassword(email: String, password: String, signUpData: JsonObject): AuthAnswer

    /** Emails the confirmation again. */
    suspend fun resendConfirmation(email: String): AuthAnswer

    /**
     * The address of [company]'s sign-in page. Keeps a fresh secret on the phone, which
     * [signInWithCompanyCode] needs, so only the last page opened can finish.
     */
    suspend fun companyPage(company: SignInCompany): String

    /** Signs in with the code the company's page came back with (see CompanySignIn.kt). */
    suspend fun signInWithCompanyCode(code: String): AuthAnswer

    /** The signed-in account's email address, or null when nobody is signed in. */
    fun signedInEmail(): String?

    /** The account's address and the one waiting for its codes, as the sign-in service has them now. */
    suspend fun accountEmails(): DataResult<AccountEmails>

    /** Asks for a new address: a six-digit code goes to the old one and to the new one. */
    suspend fun changeEmail(newEmail: String): AuthAnswer

    /** Hands in the code sent to [address], one of the two. */
    suspend fun confirmEmailChange(address: String, code: String): AuthAnswer

    /** Signs out on this device only. */
    suspend fun signOutHere(): AuthAnswer

    /** Signs out on every other device. */
    suspend fun signOutElsewhere(): AuthAnswer
}
