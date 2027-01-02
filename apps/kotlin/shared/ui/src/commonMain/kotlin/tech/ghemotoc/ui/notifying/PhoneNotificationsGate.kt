/*
 * Around every screen: keeps the phone's notifications in step and asks the one question about them
 * (S1-E16-42). Off until turned on; the question comes once, after the member follows something.
 * Who calls it: AccountClosingGate, which already stands around every screen on both phones.
 * What it calls next: PhoneNotifications in :shared:data, which keeps the rules.
 */
package tech.ghemotoc.ui.notifying

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.PhoneNotifications
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSettings__phoneNotifications__ask
import tech.ghemotoc.ui.resources.appSettings__phoneNotifications__askLine
import tech.ghemotoc.ui.resources.appSettings__phoneNotifications__noThanks
import tech.ghemotoc.ui.resources.appSettings__phoneNotifications__turnOn
import tech.ghemotoc.ui.signin.PageText

/** Follows the sign-in state and the phone's settings, and draws the question while it is open. */
@Composable
internal fun PhoneNotificationsGate() {
    val notifications = LocalGhemotocBackend.current.phoneNotifications
    LaunchedEffect(notifications) { notifications.start() }
    LifecycleResumeEffect(notifications) {
        notifications.appShown()
        onPauseOrDispose { }
    }
    val state by notifications.state.collectAsStateWithLifecycle()
    if (state.isAsking) AskWindow(notifications)
}

/** One sentence why, then yes or no. Closing the window is a no as well, so it never comes back. */
@Composable
private fun AskWindow(notifications: PhoneNotifications) = WindowPage(
    stringResource(Res.string.appSettings__phoneNotifications__ask),
    onClose = notifications::saidNo,
    buttons = {
        MainButton(stringResource(Res.string.appSettings__phoneNotifications__turnOn), notifications::turnOn)
        QuietButton(stringResource(Res.string.appSettings__phoneNotifications__noThanks), notifications::saidNo)
    },
) {
    PageText(stringResource(Res.string.appSettings__phoneNotifications__askLine))
}
