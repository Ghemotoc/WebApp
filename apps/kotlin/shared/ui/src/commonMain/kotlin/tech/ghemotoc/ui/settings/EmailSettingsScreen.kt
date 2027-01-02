/*
 * Settings › Notifications: the switch for this device (S1-E16-42) and which emails arrive
 * (APPS-ME-1; as rows since S1-E16-22; board J02, story S1-E7-02 on the website).
 * Who calls it: SettingsPartScreen.
 * What it calls next: PhoneNotificationsGroup and EmailSettingsViewModel.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.EmailDelivery
import tech.ghemotoc.core.database.NotificationKind
import tech.ghemotoc.data.EmailChoice
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.notifying.PhoneNotificationsGroup
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSettings__byEmail
import tech.ghemotoc.ui.resources.appSettings__newChapters
import tech.ghemotoc.ui.resources.notifications__emailSettings__deliveries__daily
import tech.ghemotoc.ui.resources.notifications__emailSettings__deliveries__instant
import tech.ghemotoc.ui.resources.notifications__emailSettings__deliveries__off
import tech.ghemotoc.ui.resources.notifications__emailSettings__digestNote
import tech.ghemotoc.ui.resources.notifications__emailSettings__heading
import tech.ghemotoc.ui.resources.notifications__emailSettings__kinds__comment_on_chapter
import tech.ghemotoc.ui.resources.notifications__emailSettings__kinds__comment_reply
import tech.ghemotoc.ui.resources.notifications__emailSettings__kinds__new_follower
import tech.ghemotoc.ui.resources.notifications__emailSettings__news__label
import tech.ghemotoc.ui.resources.notifications__emailSettings__requiredLabel
import tech.ghemotoc.ui.resources.notifications__emailSettings__requiredValue
import tech.ghemotoc.ui.resources.notifications__emailSettings__saveFailed

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun EmailSettingsScreen(modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "email-settings") { EmailSettingsViewModel(backend) }.model
    val title = stringResource(Res.string.notifications__emailSettings__heading)
    SettingsFrame(title, modifier) {
        SavedSettings(
            model,
            title,
            stringResource(Res.string.notifications__emailSettings__saveFailed),
        ) { settings ->
            PhoneNotificationsGroup(backend.phoneNotifications)
            EmailGroup(settings.choices) { kind, delivery ->
                model.change(
                    { it.copy(choices = it.choices.withDelivery(kind, delivery)) },
                    { backend.memberSettings.setEmail(kind, delivery) },
                )
            }
            settings.wantsNews?.let { isOn ->
                NewsEmails(isOn) { isWanted ->
                    model.change({ it.copy(wantsNews = isWanted) }, { backend.memberSettings.setNewsEmails(isWanted) })
                }
            }
        }
    }
}

/** The choices with one kind changed. */
fun List<EmailChoice>.withDelivery(kind: NotificationKind, delivery: EmailDelivery): List<EmailChoice> =
    map { if (it.kind == kind) it.copy(delivery = delivery) else it }

/** A row for each kind this version has words for, then the emails nobody can turn off. */
@Composable
private fun EmailGroup(choices: List<EmailChoice>, onPick: (NotificationKind, EmailDelivery) -> Unit) {
    val deliveries = EmailDelivery.entries.map { PickChoice(it, stringResource(deliveryName(it))) }
    SettingsGroup(
        stringResource(Res.string.appSettings__byEmail),
        hint = stringResource(Res.string.notifications__emailSettings__digestNote),
    ) {
        choices.forEach { choice ->
            val name = emailKindName(choice.kind) ?: return@forEach
            row { PickRow(stringResource(name), deliveries, choice.delivery) { onPick(choice.kind, it) } }
        }
        row {
            SettingRow(
                stringResource(Res.string.notifications__emailSettings__requiredLabel),
                onOpen = null,
                value = stringResource(Res.string.notifications__emailSettings__requiredValue),
            )
        }
    }
}

/**
 * News emails: off until the member says yes here (Law 506/2004), a yes of its own beside the
 * notifications (S1-E16-99). The words are the website's, because they are what the member agrees to.
 */
@Composable
private fun NewsEmails(isOn: Boolean, onChange: (Boolean) -> Unit) {
    LastRow { SwitchRow(stringResource(Res.string.notifications__emailSettings__news__label), hint = null, isOn, onChange) }
}

private fun emailKindName(kind: NotificationKind): StringResource? = when (kind) {
    NotificationKind.COMMENT_REPLY -> Res.string.notifications__emailSettings__kinds__comment_reply
    NotificationKind.NEW_CHAPTER -> Res.string.appSettings__newChapters
    NotificationKind.COMMENT_ON_CHAPTER -> Res.string.notifications__emailSettings__kinds__comment_on_chapter
    NotificationKind.NEW_FOLLOWER -> Res.string.notifications__emailSettings__kinds__new_follower
    else -> null
}

private fun deliveryName(delivery: EmailDelivery): StringResource = when (delivery) {
    EmailDelivery.INSTANT -> Res.string.notifications__emailSettings__deliveries__instant
    EmailDelivery.DAILY -> Res.string.notifications__emailSettings__deliveries__daily
    EmailDelivery.OFF -> Res.string.notifications__emailSettings__deliveries__off
}
