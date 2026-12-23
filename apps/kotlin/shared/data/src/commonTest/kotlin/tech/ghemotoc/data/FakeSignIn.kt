/*
 * Stand-ins for the sign-in service and the database, for the sign-in and joining tests (APPS-3c).
 * Who calls it: SignInRepositoryTest and SignUpRepositoryTest.
 */
package tech.ghemotoc.data

import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonObject

/** Answers every sign-in call with [answer] and remembers what was asked. */
class FakeAuthCalls(
    private val answer: AuthAnswer = AuthAnswer.Done,
    private val email: String? = null,
) : AuthCalls {
    /** The calls made, in order. */
    val made = mutableListOf<String>()

    /** The new address that waits for its codes, or null. */
    var pendingEmail: String? = null

    /** The sign-up data last sent. */
    var signUpData: JsonObject? = null

    /** Notes [name] and gives the prepared answer. */
    private fun note(name: String): AuthAnswer {
        made.add(name)
        return answer
    }

    override suspend fun signInWithPassword(email: String, password: String) = note("password $email")

    override suspend fun sendCode(email: String, signUpData: JsonObject?): AuthAnswer {
        this.signUpData = signUpData
        return note("send code $email")
    }

    override suspend fun signInWithCode(email: String, code: String) = note("code $email $code")

    override suspend fun sendResetLink(email: String, returnAddress: String) = note("reset $returnAddress")

    override suspend fun signUpWithPassword(email: String, password: String, signUpData: JsonObject): AuthAnswer {
        this.signUpData = signUpData
        return note("sign up $email")
    }

    override suspend fun resendConfirmation(email: String) = note("resend $email")

    override suspend fun companyPage(company: SignInCompany): String {
        made.add("page $company")
        return "https://example.com/$company"
    }

    override suspend fun signInWithCompanyCode(code: String) = note("company code $code")

    override fun signedInEmail(): String? = email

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

/** Answers each database function by name; a function without an answer can't be reached. */
class DatabaseByName(private val answers: Map<String, String>) : DatabaseCalls {
    /** The function names called, in order. */
    val names = mutableListOf<String>()

    /** The last arguments sent to each function. */
    val sentArgs = mutableMapOf<String, JsonObject?>()

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        names.add(name)
        sentArgs[name] = args
        val text = answers[name] ?: return DataResult.Failure(DataProblem.Offline)
        return DataResult.Success(readAnswer(result, text))
    }
}
