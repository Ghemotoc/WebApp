/*
 * Settings › Messages: who may start a chat (APPS-ME-1; board J09, story S1-E9-04 on the website).
 * Who calls it: SettingsPartScreen.
 * What it calls next: MessageSettingsViewModel.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.runtime.Composable
import androidx.compose.runtime.key
import androidx.compose.ui.Modifier
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.MessageAudience
import tech.ghemotoc.data.MessageAgeGroup
import tech.ghemotoc.ui.components.ChoiceGroup
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.common__nav__messages
import tech.ghemotoc.ui.resources.messages__about__adultsHint
import tech.ghemotoc.ui.resources.messages__about__audience__everyone
import tech.ghemotoc.ui.resources.messages__about__audience__nobody
import tech.ghemotoc.ui.resources.messages__about__audience__people_i_follow
import tech.ghemotoc.ui.resources.messages__settings__adultHint
import tech.ghemotoc.ui.resources.messages__settings__adultsLabel
import tech.ghemotoc.ui.resources.messages__settings__deleteNote
import tech.ghemotoc.ui.resources.messages__settings__intro
import tech.ghemotoc.ui.resources.messages__settings__saveFailed
import tech.ghemotoc.ui.resources.messages__settings__under18Hint
import tech.ghemotoc.ui.resources.messages__settings__whoLegend
import tech.ghemotoc.ui.signin.PageText

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun MessageSettingsScreen(modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val repository = backend.memberSettings
    val model = viewModel(key = "message-settings") { MessageSettingsViewModel(backend) }.model
    val title = stringResource(Res.string.common__nav__messages)
    SettingsFrame(title, modifier) {
        PageText(stringResource(Res.string.messages__settings__intro))
        SavedSettings(model, title, stringResource(Res.string.messages__settings__saveFailed)) { settings ->
            ChoiceGroup(
                stringResource(Res.string.messages__settings__whoLegend),
                MessageAudience.entries,
                settings.audience,
                { stringResource(messageAudienceName(it)) },
                onPick = { audience ->
                    model.change({ it.copy(audience = audience) }, { repository.setMessageAudience(audience) })
                },
                hint = stringResource(audienceHint(settings.ageGroup)),
            )
            // Only 16 and 17-year-olds choose: under 16 adults never write to them (story S1-E9-04).
            if (settings.ageGroup == MessageAgeGroup.Teen) {
                SwitchRow(
                    stringResource(Res.string.messages__settings__adultsLabel),
                    hint = null,
                    isOn = settings.adultsMayMessage,
                    onChange = { mayWrite ->
                        model.change(
                            { it.copy(adultsMayMessage = mayWrite) },
                            { repository.setAdultsMayMessage(mayWrite) },
                        )
                    },
                )
            }
            if (settings.ageGroup != MessageAgeGroup.Adult) {
                HintLine(stringResource(Res.string.messages__about__adultsHint))
            }
            HintLine(stringResource(Res.string.messages__settings__deleteNote))
        }
    }
}

private fun audienceHint(ageGroup: MessageAgeGroup): StringResource =
    if (ageGroup == MessageAgeGroup.Adult) {
        Res.string.messages__settings__adultHint
    } else {
        Res.string.messages__settings__under18Hint
    }

private fun messageAudienceName(audience: MessageAudience): StringResource = when (audience) {
    MessageAudience.EVERYONE -> Res.string.messages__about__audience__everyone
    MessageAudience.PEOPLE_I_FOLLOW -> Res.string.messages__about__audience__people_i_follow
    MessageAudience.NOBODY -> Res.string.messages__about__audience__nobody
}
