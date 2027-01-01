/*
 * Settings › Messages: who may start a chat (APPS-ME-1; as groups since S1-E16-22; board J09, story
 * S1-E9-04 on the website), and the emails about messages (S1-E16-37).
 * Who calls it: SettingsPartScreen.
 * What it calls next: MessageSettingsViewModel and MessageEmailGroup.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.MessageAudience
import tech.ghemotoc.data.MessageAgeGroup
import tech.ghemotoc.data.MessageSettings
import tech.ghemotoc.ui.components.ChoiceRows
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__onboarding__safety__messagesUnder16
import tech.ghemotoc.ui.resources.appSettings__adultsOff
import tech.ghemotoc.ui.resources.appSettings__letAdults
import tech.ghemotoc.ui.resources.appSettings__safety
import tech.ghemotoc.ui.resources.appSettings__whoStartsChat
import tech.ghemotoc.ui.resources.common__nav__messages
import tech.ghemotoc.ui.resources.messages__about__audience__everyone
import tech.ghemotoc.ui.resources.messages__about__audience__nobody
import tech.ghemotoc.ui.resources.messages__about__audience__people_i_follow
import tech.ghemotoc.ui.resources.messages__settings__intro
import tech.ghemotoc.ui.resources.messages__settings__saveFailed
import tech.ghemotoc.ui.resources.people__settings__blockedHeading

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun MessageSettingsScreen(modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val repository = backend.memberSettings
    val model = viewModel(key = "message-settings") { MessageSettingsViewModel(backend) }.model
    val title = stringResource(Res.string.common__nav__messages)
    SettingsFrame(title, modifier) {
        SavedSettings(model, title, stringResource(Res.string.messages__settings__saveFailed)) { settings ->
            SettingsGroup(
                stringResource(Res.string.appSettings__whoStartsChat),
                hint = stringResource(Res.string.messages__settings__intro),
            ) {
                row {
                    ChoiceRows(
                        MessageAudience.entries,
                        settings.audience,
                        { stringResource(messageAudienceName(it)) },
                        onPick = { audience ->
                            model.change({ it.copy(audience = audience) }, { repository.setMessageAudience(audience) })
                        },
                    )
                }
            }
            SafetyGroup(settings) { mayWrite ->
                model.change({ it.copy(adultsMayMessage = mayWrite) }, { repository.setAdultsMayMessage(mayWrite) })
            }
            MessageEmailGroup(settings.emails) { emails ->
                model.change({ it.copy(emails = emails) }, { repository.setMessageEmails(emails) })
            }
        }
    }
}

/**
 * Messages from adults, and the accounts that can't write at all. Only 16 and 17-year-olds choose
 * about adults: under 16 adults never write to them, and one line says so (story S1-E9-04).
 */
@Composable
private fun SafetyGroup(settings: MessageSettings, onAdults: (Boolean) -> Unit) {
    val isUnder16 = settings.ageGroup == MessageAgeGroup.Child
    SettingsGroup(
        stringResource(Res.string.appSettings__safety),
        hint = if (isUnder16) stringResource(Res.string.account__onboarding__safety__messagesUnder16) else null,
    ) {
        if (settings.ageGroup == MessageAgeGroup.Teen) {
            row {
                SwitchRow(
                    stringResource(Res.string.appSettings__letAdults),
                    hint = stringResource(Res.string.appSettings__adultsOff),
                    isOn = settings.adultsMayMessage,
                    onChange = onAdults,
                )
            }
        }
        row { BlockedAccountsRow() }
    }
}

/** The way to the blocked accounts, with how many there are. */
@Composable
internal fun BlockedAccountsRow() {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val blocked = rememberAnswer { backend.memberSettings.blockedAccounts() }
    SettingRow(
        stringResource(Res.string.people__settings__blockedHeading),
        onOpen = { navigator.open(AppRoute.SettingsPart(SettingsPage.BlockedAccounts)) },
        value = blocked?.size?.toString(),
    )
}

/** The words for an audience. */
internal fun messageAudienceName(audience: MessageAudience): StringResource = when (audience) {
    MessageAudience.EVERYONE -> Res.string.messages__about__audience__everyone
    MessageAudience.PEOPLE_I_FOLLOW -> Res.string.messages__about__audience__people_i_follow
    MessageAudience.NOBODY -> Res.string.messages__about__audience__nobody
}
