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

/** Database calls that always answer that the server can't be reached. */
internal object UnavailableDatabaseCalls : DatabaseCalls {
    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> =
        DataResult.Failure(DataProblem.ServerError)
}

/** A session that stays signed out; signing in answers that the server can't be reached. */
internal object UnavailableSessionRepository : SessionRepository {
    override val signInState: Flow<SignInState> = flowOf(SignInState.SignedOut)

    override suspend fun signInWithEmail(email: String, password: String): DataResult<Unit> =
        DataResult.Failure(DataProblem.ServerError)

    override suspend fun signOut(): DataResult<Unit> = DataResult.Success(Unit)
}
