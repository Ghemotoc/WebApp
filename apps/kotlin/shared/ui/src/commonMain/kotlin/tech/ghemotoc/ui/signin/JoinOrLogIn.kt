/*
 * The ways into Log in and Join free from other screens (APPS-3f).
 * Who calls it: the Log in tab, Library and Write for a visitor; Home for the check at start.
 * What it calls next: the routes Join, LogIn and FinishJoining.
 */
package tech.ghemotoc.ui.signin

import androidx.compose.foundation.layout.widthIn
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.Modifier
import kotlinx.coroutines.flow.first
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AppAccess
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.joinPrompt__dialog__join
import tech.ghemotoc.ui.resources.joinPrompt__dialog__logIn
import tech.ghemotoc.ui.theme.GhemotocSize

/**
 * Join free (main) and Log in (quiet).
 *
 * @param isStacked true on a page of its own, where they stand under each other (board X01).
 */
@Composable
fun JoinOrLogIn(modifier: Modifier = Modifier, isStacked: Boolean = false) {
    val navigator = LocalAppNavigator.current
    ButtonGroup(modifier.widthIn(max = GhemotocSize.widestForm), isStacked) {
        MainButton(stringResource(Res.string.joinPrompt__dialog__join), onClick = { navigator.open(AppRoute.Join) })
        QuietButton(stringResource(Res.string.joinPrompt__dialog__logIn), onClick = { navigator.open(AppRoute.LogIn) })
    }
}

/** Join free alone, on a page whose place a visitor can't use yet; Log in is one of the tabs (S1-E16-54). */
@Composable
internal fun JoinFree() {
    val navigator = LocalAppNavigator.current
    ButtonGroup { MainButton(stringResource(Res.string.joinPrompt__dialog__join), onClick = { navigator.open(AppRoute.Join) }) }
}

/** The session saved from last time, checked once while the app is open (again after no answer). */
internal class SavedSessionCheck {
    private var isDone = false

    /**
     * Asks what the saved account may do in the app; a website-only one is signed out on the way.
     *
     * @return true when the account never finished joining, so the rest should be asked now.
     */
    suspend fun needsToFinish(backend: GhemotocBackend): Boolean {
        if (isDone) return false
        // Step 1: wait until the phone has read what it saved. Nobody signed in: nothing to check,
        // and signing in later checks for itself.
        val saved = backend.session.signInState.first { it != SignInState.Checking }
        if (saved != SignInState.SignedIn) {
            isDone = true
            return false
        }
        // Step 2: ask. Without an answer (a train, a tunnel) nothing changes, and the next time
        // this tab opens asks again.
        val access = backend.signIn.checkAccess()
        isDone = access is DataResult.Success
        return access == DataResult.Success(AppAccess.NotJoined)
    }
}

/** One per running app, because each iPhone screen is a Compose tree of its own. */
private val savedSessionCheck = SavedSessionCheck()

/** Runs the check when the first tab shows, and opens Almost there when joining isn't finished. */
@Composable
fun CheckSavedSession() {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    LaunchedEffect(backend) {
        if (savedSessionCheck.needsToFinish(backend)) navigator.open(AppRoute.FinishJoining)
    }
}
