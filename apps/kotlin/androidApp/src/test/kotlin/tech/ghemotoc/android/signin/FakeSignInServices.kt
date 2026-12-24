/*
 * Stand-ins for the sign-in service and the database in the Log in and Join free tests (APPS-3f).
 * Who calls it: LogInFlowTest and JoinFlowTest.
 */
package tech.ghemotoc.android.signin

import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import tech.ghemotoc.data.AccountEmails
import tech.ghemotoc.data.AuthAnswer
import tech.ghemotoc.data.AuthCalls
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.SignInCompany

/** The answer of a function that gives nothing back. */
const val NOTHING_BACK = "{}"

/** Answers every call with [answer] and remembers which were made. */
class FakeAuth(var answer: AuthAnswer = AuthAnswer.Done) : AuthCalls {
    /** The calls made, in order. */
    val made = mutableListOf<String>()

    /** The new address that waits for its codes, or null. */
    var pendingEmail: String? = null

    /** Notes [name] and gives the prepared answer. */
    private fun note(name: String): AuthAnswer {
        made.add(name)
        return answer
    }

    override suspend fun signInWithPassword(email: String, password: String) = note("password")

    override suspend fun sendCode(email: String, signUpData: JsonObject?) = note("send code")

    override suspend fun signInWithCode(email: String, code: String) = note("code $code")

    override suspend fun sendResetLink(email: String, returnAddress: String) = note("reset")

    override suspend fun signUpWithPassword(email: String, password: String, signUpData: JsonObject) =
        note("sign up")

    override suspend fun resendConfirmation(email: String) = note("resend")

    override suspend fun companyPage(company: SignInCompany): String {
        made.add("page $company")
        return "https://example.com/$company"
    }

    override suspend fun signInWithCompanyCode(code: String) = note("company code $code")

    override fun signedInEmail(): String? = "lia.writes@example.com"

    override suspend fun accountEmails(): DataResult<AccountEmails> =
        DataResult.Success(AccountEmails(signedInEmail(), pendingEmail))

    override suspend fun changeEmail(newEmail: String): AuthAnswer {
        if (answer is AuthAnswer.Done) pendingEmail = newEmail
        return note("change email $newEmail")
    }

    override suspend fun confirmEmailChange(address: String, code: String) = note("confirm $address $code")

    override suspend fun signOutElsewhere() = note("sign out elsewhere")

    override suspend fun signOutHere(): AuthAnswer {
        made.add("sign out")
        return AuthAnswer.Done
    }
}

/** Answers each database function with JSON by name; one without an answer can't be reached. */
class FakeDatabase(vararg answers: Pair<String, String>) : DatabaseCalls {
    /** The answers, which a test may change on the way. */
    val answers = mutableMapOf(*answers)

    /** The functions called, in order. */
    val names = mutableListOf<String>()

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        names.add(name)
        val text = answers[name] ?: return DataResult.Failure(DataProblem.Offline)
        return DataResult.Success(Json.decodeFromString(result, text))
    }
}

/** A refusal by the sign-in service with its own [code]. */
fun refusedWith(code: String) = AuthAnswer.Refused(code, DataProblem.Refused)
