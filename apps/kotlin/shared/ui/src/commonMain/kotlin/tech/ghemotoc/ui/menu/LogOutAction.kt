/*
 * Logging out, for every place with a "Log out" button (S1-E16-53).
 * Who calls it: Settings and the foot of a tablet's menu.
 * What it calls next: SessionRepository.signOut().
 */
package tech.ghemotoc.ui.menu

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.SessionRepository
import tech.ghemotoc.ui.data.LocalGhemotocBackend

/** One button's log out. */
class LogOutAction(private val session: SessionRepository, private val scope: CoroutineScope) {
    /** True while a press is being answered. */
    var isBusy: Boolean by mutableStateOf(false)
        private set

    /** True when it didn't work, until the next press. */
    var hasFailed: Boolean by mutableStateOf(false)
        private set

    /** Logs out on this device. */
    fun logOut() {
        if (isBusy) return
        isBusy = true
        scope.launch {
            hasFailed = session.signOut() is DataResult.Failure
            isBusy = false
        }
    }
}

/** The action for the button on this page. */
@Composable
fun rememberLogOut(): LogOutAction {
    val session = LocalGhemotocBackend.current.session
    val scope = rememberCoroutineScope()
    return remember(session) { LogOutAction(session, scope) }
}
