/*
 * While the signed-in account is closing, the closing page takes the place of every screen
 * (APPS-ME-2; story S1-E13-03, board J18; the website's AccountClosingGate).
 * Who calls it: TabRoot, SearchRoot and RouteScreen, so both phones have it on every screen.
 * What it calls next: AccountDeletionKeeper, ClosingAccountPage, ReopeningPage and PhoneNotificationsGate;
 * TimeZoneKeeper and OnlineStatusKeeper, because the gate is on every page.
 *
 * Why a gate: a closing account can't write and is hidden from everyone, so any other screen
 * would only show errors. Log in and Join free stay outside it.
 */
package tech.ghemotoc.ui.account

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AccountClosing
import tech.ghemotoc.data.ONLINE_REFRESH_MILLIS
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.components.Notice
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.notifying.PhoneNotificationsGate
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.accountDeletion__closing__kept
import tech.ghemotoc.ui.state.RepeatWhileInView

/** Draws [content], or the closing page. @param modifier size and padding from the frame. */
@Composable
internal fun AccountClosingGate(modifier: Modifier, content: @Composable () -> Unit) {
    val backend = LocalGhemotocBackend.current
    val keeper = backend.accountDeletion
    // The gate is around every screen, so the account learns the phone's clock here (S1-E16-37).
    LaunchedEffect(backend) { backend.timeZone.start() }
    val closing by keeper.closing.collectAsStateWithLifecycle()
    when (val now = closing) {
        AccountClosing.No -> {
            // A member who chose "Show when I'm online" is shown while a page is in view (S1-E16-98).
            RepeatWhileInView(backend.onlineStatus, ONLINE_REFRESH_MILLIS, backend.onlineStatus::appIsOpen)
            content()
        }
        is AccountClosing.Requested -> ClosingAccountPage(now.deleteAfter, modifier)
        is AccountClosing.Reopening -> ReopeningPage(now.hasFailed, keeper::tryReopening, modifier)
    }
    PhoneNotificationsGate()
    WelcomeBack(isClosing = closing != AccountClosing.No, modifier)
}

/** "Welcome back", once, when an account that was closing is open again (board J18b). */
@Composable
private fun WelcomeBack(isClosing: Boolean, modifier: Modifier) {
    val signInState by LocalGhemotocBackend.current.session.signInState.collectAsState(SignInState.Checking)
    var wasClosing by remember { mutableStateOf(isClosing) }
    if (isClosing) wasClosing = true
    // Logging out also ends the closing page; nobody is welcomed back then.
    if (signInState == SignInState.SignedOut) wasClosing = false
    if (!wasClosing || isClosing) return
    Box(modifier.fillMaxSize(), contentAlignment = Alignment.BottomCenter) {
        Notice(stringResource(Res.string.accountDeletion__closing__kept), onShown = { wasClosing = false })
    }
}
