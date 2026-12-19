/*
 * Signing in and out, and whether someone is signed in (APPS-3).
 * Who calls it: the sign-in screens and the app's start, through GhemotocBackend.session.
 * What it calls next: Supabase Auth, which keeps the session on the device and refreshes it.
 *
 * Staff accounts never sign in to an app (Robert, 1 Dec 2026); that check arrives with APPS-2f,
 * after the STAFF work. The database already refuses every staff action without a staff session.
 */
package tech.ghemotoc.data

import io.github.jan.supabase.SupabaseClient
import io.github.jan.supabase.auth.auth
import io.github.jan.supabase.auth.providers.builtin.Email
import io.github.jan.supabase.auth.status.SessionStatus
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map

/** Whether a member is signed in on this device. */
enum class SignInState {
    /** The app is still reading the saved session: show the launch screen, not Log in. */
    Checking,

    /** A member is signed in. */
    SignedIn,

    /** Nobody is signed in, or the session could not be refreshed. */
    SignedOut,
}

/** Signs members in and out. */
interface SessionRepository {
    /** The sign-in state now and every change after it. */
    val signInState: Flow<SignInState>

    /** Signs in with an email address and password, like Log in on the website. */
    suspend fun signInWithEmail(email: String, password: String): DataResult<Unit>

    /** Signs out on this device. */
    suspend fun signOut(): DataResult<Unit>
}

/** [SessionRepository] through Supabase Auth. */
internal class SupabaseSessionRepository(private val client: SupabaseClient) : SessionRepository {
    override val signInState: Flow<SignInState> =
        client.auth.sessionStatus.map { status ->
            when (status) {
                is SessionStatus.Authenticated -> SignInState.SignedIn
                is SessionStatus.Initializing -> SignInState.Checking
                // NotAuthenticated and a failed refresh both mean: show Log in.
                else -> SignInState.SignedOut
            }
        }

    override suspend fun signInWithEmail(email: String, password: String): DataResult<Unit> =
        runCatchingData {
            client.auth.signInWith(Email) {
                this.email = email.trim()
                this.password = password
            }
        }

    override suspend fun signOut(): DataResult<Unit> = runCatchingData { client.auth.signOut() }
}
