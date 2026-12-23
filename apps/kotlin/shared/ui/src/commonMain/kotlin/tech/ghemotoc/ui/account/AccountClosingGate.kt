/*
 * While the signed-in account is closing, the closing page takes the place of every screen
 * (APPS-ME-2; story S1-E13-03, board J18; the website's AccountClosingGate).
 * Who calls it: TabRoot, SearchRoot and RouteScreen, so both phones have it on every screen.
 * What it calls next: AccountDeletionKeeper, ClosingAccountPage and ReopeningPage.
 *
 * Why a gate: a closing account can't write and is hidden from everyone, so any other screen
 * would only show errors. Log in and Join free stay outside it.
 */
package tech.ghemotoc.ui.account

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import tech.ghemotoc.data.AccountClosing
import tech.ghemotoc.ui.data.LocalGhemotocBackend

/** Draws [content], or the closing page. @param modifier size and padding from the frame. */
@Composable
internal fun AccountClosingGate(modifier: Modifier, content: @Composable () -> Unit) {
    val keeper = LocalGhemotocBackend.current.accountDeletion
    val closing by keeper.closing.collectAsStateWithLifecycle()
    when (val now = closing) {
        AccountClosing.No -> content()
        is AccountClosing.Requested -> ClosingAccountPage(now.deleteAfter, modifier)
        is AccountClosing.Reopening -> ReopeningPage(now.hasFailed, keeper::tryReopening, modifier)
    }
}
