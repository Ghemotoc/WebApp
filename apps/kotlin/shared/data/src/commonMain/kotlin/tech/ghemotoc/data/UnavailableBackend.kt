/*
 * The stand-in backend for a build with no database settings, or with settings BackendConfig
 * refused (APPS-3).
 * Who calls it: the frames, when they can't connect: phoneBackend ?: GhemotocBackend.unavailable().
 * What it calls next: nothing; every call answers DataProblem.ServerError.
 *
 * Why not crash or pass null: every screen already draws ScreenState.Problem with Try again, so
 * a build without settings shows "could not load" on each screen instead of crashing, and no
 * screen needs a null check (Kotlin in Action, Aigner et al., 2024: model only valid states).
 */
package tech.ghemotoc.data

import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flowOf
import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonObject
import kotlin.time.Duration

/** Database calls that always answer that the server can't be reached. */
internal object UnavailableDatabaseCalls : DatabaseCalls {
    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> =
        DataResult.Failure(DataProblem.ServerError)
}

/** A session that stays signed out. */
internal object UnavailableSessionRepository : SessionRepository {
    override val signInState: Flow<SignInState> = flowOf(SignInState.SignedOut)

    override suspend fun signOut(): DataResult<Unit> = DataResult.Success(Unit)
}

/** Signing in and joining always answer that the server can't be reached. */
internal object UnavailableAuthCalls : AuthCalls {
    private val unreachable = AuthAnswer.Failed(DataProblem.ServerError)

    override suspend fun signInWithPassword(email: String, password: String): AuthAnswer = unreachable

    override suspend fun sendCode(email: String, signUpData: JsonObject?): AuthAnswer = unreachable

    override suspend fun signInWithCode(email: String, code: String): AuthAnswer = unreachable

    override suspend fun sendResetLink(email: String, returnAddress: String): AuthAnswer = unreachable

    override suspend fun signUpWithPassword(email: String, password: String, signUpData: JsonObject): AuthAnswer =
        unreachable

    override suspend fun resendConfirmation(email: String): AuthAnswer = unreachable

    // Never opened: with no table to read, no company is switched on.
    override suspend fun companyPage(company: SignInCompany): String = ""

    override suspend fun signInWithCompanyCode(code: String): AuthAnswer = unreachable

    override fun signedInEmail(): String? = null

    override suspend fun accountEmails(): DataResult<AccountEmails> = DataResult.Failure(DataProblem.ServerError)

    override suspend fun changeEmail(newEmail: String): AuthAnswer = unreachable

    override suspend fun confirmEmailChange(address: String, code: String): AuthAnswer = unreachable

    override suspend fun signOutHere(): AuthAnswer = AuthAnswer.Done

    override suspend fun signOutElsewhere(): AuthAnswer = unreachable
}

/** Tables that can't be read. */
internal object UnavailableTableReads : TableReads {
    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> =
        DataResult.Failure(DataProblem.ServerError)

    override suspend fun <R> rowsWhere(
        table: String,
        columns: String,
        column: String,
        value: String,
        row: KSerializer<R>,
    ): DataResult<List<R>> = DataResult.Failure(DataProblem.ServerError)
}

/** Private files that can't be reached. */
internal object UnavailableFileAddresses : FileAddresses {
    override suspend fun signed(bucket: String, path: String, life: Duration): DataResult<String> =
        DataResult.Failure(DataProblem.ServerError)
}
