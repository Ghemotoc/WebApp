/*
 * Settings › Notifications: which emails arrive (APPS-ME-1; board J02, story S1-E7-02 on the
 * website). The phone's own notifications come with the push story (S1-E7-03).
 * Who calls it: SettingsPartScreen.
 * What it calls next: EmailSettingsViewModel.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.runtime.key
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.EmailDelivery
import tech.ghemotoc.core.database.NotificationKind
import tech.ghemotoc.data.EmailChoice
import tech.ghemotoc.ui.components.ChoiceGroup
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.SectionHeading
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.notifications__emailSettings__deliveries__daily
import tech.ghemotoc.ui.resources.notifications__emailSettings__deliveries__instant
import tech.ghemotoc.ui.resources.notifications__emailSettings__deliveries__off
import tech.ghemotoc.ui.resources.notifications__emailSettings__digestNote
import tech.ghemotoc.ui.resources.notifications__emailSettings__heading
import tech.ghemotoc.ui.resources.notifications__emailSettings__intro
import tech.ghemotoc.ui.resources.notifications__emailSettings__kinds__comment_on_chapter
import tech.ghemotoc.ui.resources.notifications__emailSettings__kinds__comment_reply
import tech.ghemotoc.ui.resources.notifications__emailSettings__kinds__new_chapter
import tech.ghemotoc.ui.resources.notifications__emailSettings__kinds__new_follower
import tech.ghemotoc.ui.resources.notifications__emailSettings__noMarketing
import tech.ghemotoc.ui.resources.notifications__emailSettings__requiredLabel
import tech.ghemotoc.ui.resources.notifications__emailSettings__requiredValue
import tech.ghemotoc.ui.resources.notifications__emailSettings__saveFailed
import tech.ghemotoc.ui.signin.PageText

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun EmailSettingsScreen(modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "email-settings") { EmailSettingsViewModel(backend) }.model
    val title = stringResource(Res.string.notifications__emailSettings__heading)
    SettingsFrame(title, modifier) {
        PageText(stringResource(Res.string.notifications__emailSettings__intro))
        SavedSettings(
            model,
            title,
            stringResource(Res.string.notifications__emailSettings__saveFailed),
        ) { choices ->
            choices.forEach { choice ->
                EmailKind(choice) { delivery ->
                    model.change(
                        { rows -> rows.withDelivery(choice.kind, delivery) },
                        { backend.memberSettings.setEmail(choice.kind, delivery) },
                    )
                }
            }
            AlwaysSent()
            HintLine(stringResource(Res.string.notifications__emailSettings__digestNote))
            HintLine(stringResource(Res.string.notifications__emailSettings__noMarketing))
        }
    }
}

/** The choices with one kind changed. */
fun List<EmailChoice>.withDelivery(kind: NotificationKind, delivery: EmailDelivery): List<EmailChoice> =
    map { if (it.kind == kind) it.copy(delivery = delivery) else it }

/** One kind with its three choices; nothing for a kind this version has no words for. */
@Composable
private fun EmailKind(choice: EmailChoice, onPick: (EmailDelivery) -> Unit) {
    val name = emailKindName(choice.kind) ?: return
    ChoiceGroup(
        stringResource(name),
        EmailDelivery.entries,
        choice.delivery,
        { stringResource(deliveryName(it)) },
        onPick,
    )
}

/** The emails nobody can turn off. */
@Composable
private fun AlwaysSent() {
    Column(Modifier.semantics(mergeDescendants = true) { }) {
        SectionHeading(stringResource(Res.string.notifications__emailSettings__requiredLabel))
        PageText(stringResource(Res.string.notifications__emailSettings__requiredValue))
    }
}

private fun emailKindName(kind: NotificationKind): StringResource? = when (kind) {
    NotificationKind.COMMENT_REPLY -> Res.string.notifications__emailSettings__kinds__comment_reply
    NotificationKind.NEW_CHAPTER -> Res.string.notifications__emailSettings__kinds__new_chapter
    NotificationKind.COMMENT_ON_CHAPTER -> Res.string.notifications__emailSettings__kinds__comment_on_chapter
    NotificationKind.NEW_FOLLOWER -> Res.string.notifications__emailSettings__kinds__new_follower
    else -> null
}

private fun deliveryName(delivery: EmailDelivery): StringResource = when (delivery) {
    EmailDelivery.INSTANT -> Res.string.notifications__emailSettings__deliveries__instant
    EmailDelivery.DAILY -> Res.string.notifications__emailSettings__deliveries__daily
    EmailDelivery.OFF -> Res.string.notifications__emailSettings__deliveries__off
}
