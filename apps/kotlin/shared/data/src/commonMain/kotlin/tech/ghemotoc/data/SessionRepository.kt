/*
 * Whether someone is signed in on this device, and signing out (APPS-3).
 * Who calls it: the app's start and every screen that differs signed in, through
 * GhemotocBackend.session. Signing in is SignInRepository; joining is SignUpRepository.
 * What it calls next: Supabase Auth, which keeps the session on the device and refreshes it.
 */
package tech.ghemotoc.data

import io.github.jan.supabase.SupabaseClient
import io.github.jan.supabase.auth.auth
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

/** Whose app this is now (S1-E16-92). */
sealed interface AccountHere {
    /** Not sure: the saved session is still being read, or it can't be renewed without a connection. */
    data object Unknown : AccountHere

    /** Nobody: the person logged out, or the account is closed. */
    data object Nobody : AccountHere

    /** A member. @property key the same as [SessionRepository.accountKey], with the same rules. */
    data class Member(val key: String) : AccountHere {
        /** Without the key, so it never lands in a log. */
        override fun toString(): String = "Member"
    }
}

/** The sign-in state, and signing out. */
interface SessionRepository {
    /** The sign-in state now and every change after it. */
    val signInState: Flow<SignInState>

    /**
     * Which account this device holds, or null for none. Only for telling two members of one phone
     * apart on the phone itself: never show it, log it or put it in an address (CLAUDE.md rule 15).
     */
    val accountKey: String? get() = null

    /**
     * Whose app this is, now and after every change. Unlike [signInState] it tells a person who logged out
     * from one whose connection is gone, so nobody loses the open pages in a tunnel.
     */
    val accountHere: Flow<AccountHere>
        get() = signInState.map { state ->
            when (state) {
                SignInState.SignedIn -> AccountHere.Member(accountKey.orEmpty())
                SignInState.SignedOut -> AccountHere.Nobody
                SignInState.Checking -> AccountHere.Unknown
            }
        }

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

    override val accountKey: String? get() = client.auth.currentUserOrNull()?.id

    override val accountHere: Flow<AccountHere> =
        client.auth.sessionStatus.map { status ->
            when (status) {
                is SessionStatus.Authenticated -> status.session.user?.id?.let(AccountHere::Member) ?: AccountHere.Unknown
                is SessionStatus.NotAuthenticated -> AccountHere.Nobody
                else -> AccountHere.Unknown
            }
        }

    override suspend fun signOut(): DataResult<Unit> = runCatchingData { client.auth.signOut() }
}
