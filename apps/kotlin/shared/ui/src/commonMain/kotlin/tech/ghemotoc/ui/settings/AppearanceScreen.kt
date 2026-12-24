/*
 * Settings › Appearance: day or night, and where text sizes are set (S1-E16-22; board J05).
 * Who calls it: SettingsPartScreen.
 * What it calls next: AppChoices, which keeps the look on this phone.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ChoiceRows
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.platform.LookChoice
import tech.ghemotoc.ui.platform.isApplePhone
import tech.ghemotoc.ui.platform.rememberAppChoices
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSettings__day
import tech.ghemotoc.ui.resources.appSettings__followsTextSizeIphone
import tech.ghemotoc.ui.resources.appSettings__followsTextSizePhone
import tech.ghemotoc.ui.resources.appSettings__samePhone
import tech.ghemotoc.ui.resources.appSettings__textSizeInStories
import tech.ghemotoc.ui.resources.appearance__eyebrow
import tech.ghemotoc.ui.resources.appearance__heading
import tech.ghemotoc.ui.resources.appearance__modes__night
import tech.ghemotoc.ui.resources.readingSettings__settings__textSize

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun AppearanceScreen(modifier: Modifier) {
    val choices = rememberAppChoices()
    val navigator = LocalAppNavigator.current
    SettingsFrame(stringResource(Res.string.appearance__eyebrow), modifier) {
        SettingsGroup(stringResource(Res.string.appearance__heading)) {
            row { ChoiceRows(LookChoice.entries, choices.look, { stringResource(lookName(it)) }, onPick = choices::pickLook) }
        }
        SettingsGroup(stringResource(Res.string.readingSettings__settings__textSize)) {
            // Only tells: the phone's own settings change it, for every app at once.
            row { SettingRow(stringResource(followsTextSize), onOpen = null) }
            row {
                SettingRow(
                    stringResource(Res.string.appSettings__textSizeInStories),
                    onOpen = { navigator.open(AppRoute.SettingsPart(SettingsPage.Reading)) },
                )
            }
        }
    }
}

private val followsTextSize: StringResource =
    if (isApplePhone) Res.string.appSettings__followsTextSizeIphone else Res.string.appSettings__followsTextSizePhone

/** The words for a look. */
internal fun lookName(look: LookChoice): StringResource = when (look) {
    LookChoice.SameAsPhone -> Res.string.appSettings__samePhone
    LookChoice.Day -> Res.string.appSettings__day
    LookChoice.Night -> Res.string.appearance__modes__night
}
