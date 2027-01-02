/*
 * The switch for notifications on this device (S1-E16-42).
 * Who calls it: EmailSettingsScreen (Settings › Notifications), above the emails.
 * What it calls next: PhoneNotifications, and the app's page in the device's settings.
 */
package tech.ghemotoc.ui.notifying

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.PhoneNotificationState
import tech.ghemotoc.data.PhoneNotifications
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSettings__phoneNotifications__blocked
import tech.ghemotoc.ui.resources.appSettings__phoneNotifications__failed
import tech.ghemotoc.ui.resources.appSettings__phoneNotifications__group
import tech.ghemotoc.ui.resources.appSettings__phoneNotifications__openSettings
import tech.ghemotoc.ui.resources.appSettings__phoneNotifications__row

/** Draws nothing while notifications aren't offered: the switch is off, or this build can't send any. */
@Composable
internal fun PhoneNotificationsGroup(notifications: PhoneNotifications) {
    val state by notifications.state.collectAsStateWithLifecycle()
    if (!state.isOffered) return
    SettingsGroup(stringResource(Res.string.appSettings__phoneNotifications__group)) {
        row {
            SwitchRow(
                stringResource(Res.string.appSettings__phoneNotifications__row),
                // Right under the switch, so the reason is read before the way out.
                hint = hintFor(state),
                // Blocked by the device nothing comes, so the switch doesn't say it does.
                isOn = state.isOn && !state.isBlocked,
                onChange = { isOn -> if (isOn) notifications.turnOn() else notifications.turnOff() },
            )
        }
        if (state.isBlocked) {
            row {
                SettingRow(
                    stringResource(Res.string.appSettings__phoneNotifications__openSettings),
                    onOpen = notifications::openPhoneSettings,
                    keepsArrow = true,
                )
            }
        }
    }
}

/** What keeps the switch from working, or null. */
@Composable
private fun hintFor(state: PhoneNotificationState): String? = when {
    state.isBlocked -> stringResource(Res.string.appSettings__phoneNotifications__blocked, GhemotocBrand.productName)
    state.hasFailed -> stringResource(Res.string.appSettings__phoneNotifications__failed)
    else -> null
}
