/*
 * The supabase-kt side of signing in (APPS-2f, APPS-3c).
 * Who calls it: GhemotocBackend builds it; SignInRepository and SignUpRepository use it.
 * What it calls next: Supabase Auth, which keeps the session on the device.
 *
 * Nothing here logs an address, a password, a code or a token (CLAUDE.md rule 12).
 */
package tech.ghemotoc.data

import io.github.jan.supabase.SupabaseClient
import io.github.jan.supabase.auth.OtpType
import io.github.jan.supabase.auth.SignOutScope
import io.github.jan.supabase.auth.auth
import io.github.jan.supabase.auth.exception.AuthRestException
import io.github.jan.supabase.auth.providers.Apple
import io.github.jan.supabase.auth.providers.Google
import io.github.jan.supabase.auth.providers.builtin.Email
import io.github.jan.supabase.auth.providers.builtin.OTP
import kotlinx.coroutines.CancellationException
import kotlinx.serialization.json.JsonObject

/** [AuthCalls] through the Supabase client. */
internal class SupabaseAuthCalls(private val client: SupabaseClient) : AuthCalls {
    override suspend fun signInWithPassword(email: String, password: String): AuthAnswer =
        answerOf {
            client.auth.signInWith(Email) {
                this.email = email
                this.password = password
            }
        }

    override suspend fun sendCode(email: String, signUpData: JsonObject?): AuthAnswer =
        answerOf {
            client.auth.signInWith(OTP) {
                this.email = email
                data = signUpData
                createUser = signUpData != null
            }
        }

    override suspend fun signInWithCode(email: String, code: String): AuthAnswer =
        // Named on purpose: a second verifyEmailOtp() takes a link's token hash in the same place.
        answerOf { client.auth.verifyEmailOtp(type = OtpType.Email.EMAIL, email = email, token = code) }

    override suspend fun sendResetLink(email: String, returnAddress: String): AuthAnswer =
        answerOf { client.auth.resetPasswordForEmail(email, redirectUrl = returnAddress) }

    override suspend fun signUpWithPassword(email: String, password: String, signUpData: JsonObject): AuthAnswer =
        answerOf {
            client.auth.signUpWith(Email) {
                this.email = email
                this.password = password
                data = signUpData
            }
        }

    override suspend fun resendConfirmation(email: String): AuthAnswer =
        answerOf { client.auth.resendEmail(OtpType.Email.SIGNUP, email) }

    // supabase-kt can add the secret by itself, but only through a setting for the whole app, and
    // that would also change the links in our emails, which open on the website. So it is added here.
    override suspend fun companyPage(company: SignInCompany): String {
        // Step 1: a fresh secret, kept on the phone until the code comes back.
        val secret = newPageSecret()
        client.auth.codeVerifierCache.saveCodeVerifier(secret)
        // Step 2: the page's address, with only the secret's fingerprint in it.
        val provider = when (company) {
            SignInCompany.Google -> Google
            SignInCompany.Apple -> Apple
        }
        return client.auth.getOAuthUrl(provider, COMPANY_RETURN_ADDRESS) {
            queryParams["code_challenge"] = fingerprintOf(secret)
            queryParams["code_challenge_method"] = "s256"
        }
    }

    override suspend fun signInWithCompanyCode(code: String): AuthAnswer =
        answerOf { client.auth.exchangeCodeForSession(code) }

    override fun signedInEmail(): String? = client.auth.currentUserOrNull()?.email

    override suspend fun accountEmails(): DataResult<AccountEmails> {
        if (client.auth.currentUserOrNull() == null) return DataResult.Failure(DataProblem.SignedOut)
        return runCatchingData {
            val account = client.auth.retrieveUserForCurrentSession(updateSession = true)
            // The service answers "" when no change is waiting.
            AccountEmails(account.email, account.newEmail?.takeIf { it.isNotBlank() })
        }
    }

    override suspend fun changeEmail(newEmail: String): AuthAnswer =
        answerOf { client.auth.updateUser { email = newEmail } }

    // The first of the two codes answers without a new session, which supabase-kt reads as verified.
    override suspend fun confirmEmailChange(address: String, code: String): AuthAnswer =
        answerOf { client.auth.verifyEmailOtp(type = OtpType.Email.EMAIL_CHANGE, email = address, token = code) }

    override suspend fun signOutHere(): AuthAnswer = answerOf { client.auth.signOut(SignOutScope.LOCAL) }

    override suspend fun signOutElsewhere(): AuthAnswer = answerOf { client.auth.signOut(SignOutScope.OTHERS) }
}

/**
 * Runs [block] and turns what happened into an [AuthAnswer].
 * A cancelled coroutine (the member left the screen) is passed on, never turned into an answer.
 */
internal suspend fun answerOf(block: suspend () -> Unit): AuthAnswer =
    try {
        block()
        AuthAnswer.Done
    } catch (cancelled: CancellationException) {
        throw cancelled
    } catch (refusal: AuthRestException) {
        // Supabase Auth named its reason; the caller knows which codes have their own words.
        AuthAnswer.Refused(refusal.error, problemFor(refusal.statusCode))
    } catch (failure: Throwable) {
        AuthAnswer.Failed(problemForThrowable(failure))
    }
