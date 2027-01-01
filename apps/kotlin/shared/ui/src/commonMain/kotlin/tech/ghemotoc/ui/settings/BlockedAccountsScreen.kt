/*
 * Settings › Blocked accounts (APPS-ME-1; story S1-E5-05 on the website).
 * Who calls it: SettingsPartScreen.
 * What it calls next: BlockedAccountsViewModel and BlockRepository.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.BlockedAccount
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.PushedPage
import tech.ghemotoc.ui.people.PersonRow
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.people__settings__blockedEmpty
import tech.ghemotoc.ui.resources.people__settings__blockedHeading
import tech.ghemotoc.ui.resources.people__settings__unblock
import tech.ghemotoc.ui.resources.people__settings__unblockLabel
import tech.ghemotoc.ui.resources.privacy__settings__saveFailed
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.theme.GhemotocIcons

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun BlockedAccountsScreen(modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "blocked-accounts") { BlockedAccountsViewModel(backend) }.model
    val title = stringResource(Res.string.people__settings__blockedHeading)
    val state by model.state.collectAsStateWithLifecycle()
    if ((state as? ScreenState.Ready)?.value?.isEmpty() == true) return NobodyBlocked(title, modifier)
    SettingsFrame(title, modifier) {
        SavedSettings(model, title, stringResource(Res.string.privacy__settings__saveFailed)) { accounts ->
            Column {
                accounts.forEach { account ->
                    AccountRow(account) {
                        model.change(
                            { rows -> rows.filterNot { it.handle == account.handle } },
                            { backend.blocks.setBlock(account.handle, false) },
                        )
                    }
                }
            }
        }
    }
}

/** Nobody is blocked: one message in the middle of the page (board X56b). */
@Composable
private fun NobodyBlocked(title: String, modifier: Modifier) = PushedPage(modifier, title) {
    StartPage(isInMargins = true) {
        StartMessage(stringResource(Res.string.people__settings__blockedEmpty), tile = GhemotocIcons.Settings)
    }
}

/** The name with Unblock beside it. */
@Composable
private fun AccountRow(account: BlockedAccount, onUnblock: () -> Unit) {
    val label = stringResource(Res.string.people__settings__unblockLabel, account.handle)
    PersonRow(account.displayName, account.handle, line = "@${account.handle}", onOpen = null) {
        // Read with the username: a list of buttons that only say Unblock can't be told apart.
        QuietButton(stringResource(Res.string.people__settings__unblock), onUnblock, spokenText = label, isSmall = true)
    }
}
