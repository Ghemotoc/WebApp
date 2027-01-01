/*
 * "Emails about messages" in Settings › Messages (S1-E16-37; the website's MessageEmailSettings, idea
 * 6 of bundle IDEAS-2).
 * Who calls it: MessageSettingsScreen.
 * What it calls next: the shared switch and menu rows. Each choice saves by itself, like the rest of
 * Settings, so there is no Save button as on the website.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.MessageEmails
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.messages__emails__emailsLabel
import tech.ghemotoc.ui.resources.messages__emails__heading
import tech.ghemotoc.ui.resources.messages__emails__intro
import tech.ghemotoc.ui.resources.messages__emails__localClock
import tech.ghemotoc.ui.resources.messages__emails__quietFrom
import tech.ghemotoc.ui.resources.messages__emails__quietHint
import tech.ghemotoc.ui.resources.messages__emails__quietLabel
import tech.ghemotoc.ui.resources.messages__emails__quietUntil
import tech.ghemotoc.ui.resources.messages__emails__romanianClock
import tech.ghemotoc.ui.resources.messages__emails__under18Hint

/**
 * The group. Only times the database takes can be picked, so no choice is refused.
 *
 * @param emails the choices now.
 * @param onChange the choices with one thing changed.
 */
@Composable
internal fun MessageEmailGroup(emails: MessageEmails, onChange: (MessageEmails) -> Unit) {
    SettingsGroup(stringResource(Res.string.messages__emails__heading), hint = quietHoursHint(emails)) {
        row {
            SwitchRow(
                stringResource(Res.string.messages__emails__emailsLabel),
                hint = stringResource(Res.string.messages__emails__intro),
                isOn = emails.areOn,
                onChange = { onChange(emails.copy(areOn = it)) },
            )
        }
        row {
            SwitchRow(
                stringResource(Res.string.messages__emails__quietLabel),
                hint = null,
                isOn = emails.showsHours,
                onChange = { onChange(emails.copy(hasQuietHours = it)) },
                // Under 18 quiet hours stay on (Q50); the hint says so.
                isLocked = emails.mustKeepQuietHours,
            )
        }
        if (emails.showsHours) {
            row {
                TimeRow(stringResource(Res.string.messages__emails__quietFrom), emails.startTimes(), emails.quietFrom) {
                    onChange(emails.copy(quietFrom = it))
                }
            }
            row {
                TimeRow(stringResource(Res.string.messages__emails__quietUntil), emails.endTimes(), emails.quietUntil) {
                    onChange(emails.copy(quietUntil = it))
                }
            }
        }
    }
}

/** One time and the menu of the others. */
@Composable
private fun TimeRow(name: String, times: List<String>, picked: String, onPick: (String) -> Unit) =
    PickRow(name, times.map { PickChoice(it, it) }, picked, onPick)

/** What quiet hours do, and whose clock they follow (S1-E7-04). */
@Composable
private fun quietHoursHint(emails: MessageEmails): String {
    val backend = LocalGhemotocBackend.current
    val followsOwnClock = rememberAnswer { backend.timeZone.followsOwnClock() } ?: false
    val rule = if (emails.mustKeepQuietHours) Res.string.messages__emails__under18Hint else Res.string.messages__emails__quietHint
    val clock = if (followsOwnClock) Res.string.messages__emails__localClock else Res.string.messages__emails__romanianClock
    return "${stringResource(rule)} ${stringResource(clock)}"
}
