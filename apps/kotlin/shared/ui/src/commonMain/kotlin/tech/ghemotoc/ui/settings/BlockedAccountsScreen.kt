/*
 * Settings › Blocked accounts (APPS-ME-1; story S1-E5-05 on the website).
 * Who calls it: SettingsPartScreen.
 * What it calls next: BlockedAccountsViewModel and BlockRepository.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.key
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.BlockedAccount
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.MetaText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.people__settings__blockedEmpty
import tech.ghemotoc.ui.resources.people__settings__blockedHeading
import tech.ghemotoc.ui.resources.people__settings__unblock
import tech.ghemotoc.ui.resources.people__settings__unblockLabel
import tech.ghemotoc.ui.resources.privacy__settings__saveFailed
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun BlockedAccountsScreen(modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "blocked-accounts") { BlockedAccountsViewModel(backend) }.model
    val title = stringResource(Res.string.people__settings__blockedHeading)
    SettingsFrame(title, modifier) {
        SavedSettings(model, title, stringResource(Res.string.privacy__settings__saveFailed)) { accounts ->
            if (accounts.isEmpty()) PageText(stringResource(Res.string.people__settings__blockedEmpty))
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

/** The name with Unblock beside it. */
@Composable
private fun AccountRow(account: BlockedAccount, onUnblock: () -> Unit) {
    val label = stringResource(Res.string.people__settings__unblockLabel, account.handle)
    Column {
        Row(
            Modifier.fillMaxWidth().padding(vertical = GhemotocSpace.medium),
            horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Column(Modifier.weight(1f)) {
                Text(
                    account.displayName,
                    style = GhemotocText.label,
                    color = GhemotocTokens.colors.heading,
                )
                MetaText("@${account.handle}")
            }
            // Read with the username: a list of buttons that only say Unblock can't be told apart.
            QuietButton(
                stringResource(Res.string.people__settings__unblock),
                onUnblock,
                Modifier.semantics { contentDescription = label },
            )
        }
        HorizontalDivider(color = GhemotocTokens.colors.border)
    }
}
