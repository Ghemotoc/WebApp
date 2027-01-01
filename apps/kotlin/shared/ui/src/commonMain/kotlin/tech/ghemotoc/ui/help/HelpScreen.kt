/*
 * Help and support: the ways to an answer (S1-E16-22; boards J14 and X34).
 * Who calls it: SettingsPartScreen.
 * What it calls next: Help center, Support requests and Contact us, and the two windows.
 */
package tech.ghemotoc.ui.help

import androidx.compose.foundation.layout.Box
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.Notice
import tech.ghemotoc.ui.components.NoticeAction
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appHelp__bugSent
import tech.ghemotoc.ui.resources.appHelp__helpCenter
import tech.ghemotoc.ui.resources.appHelp__new
import tech.ghemotoc.ui.resources.appHelp__view
import tech.ghemotoc.ui.resources.appSettings__answersCome
import tech.ghemotoc.ui.resources.appSettings__helpAndSupport
import tech.ghemotoc.ui.resources.contact__pageName
import tech.ghemotoc.ui.resources.inbox__title
import tech.ghemotoc.ui.resources.support__list__title
import tech.ghemotoc.ui.resources.support__list__write
import tech.ghemotoc.ui.resources.trial__bugReport__title
import tech.ghemotoc.ui.settings.SettingsFrame
import tech.ghemotoc.ui.settings.rememberAnswer

/** Which window is open over a page of Help. */
private enum class HelpWindow { Ask, Bug }

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun HelpScreen(modifier: Modifier) {
    val navigator = LocalAppNavigator.current
    val open = { page: SettingsPage -> navigator.open(AppRoute.SettingsPart(page)) }
    var window by rememberSaveable { mutableStateOf<HelpWindow?>(null) }
    var bugReference by rememberSaveable { mutableStateOf<String?>(null) }
    Box(modifier) {
        SettingsFrame(stringResource(Res.string.appSettings__helpAndSupport), Modifier) {
            if (isVisitor()) VisitorRows(open) else HelpRows(open, onAsk = { window = HelpWindow.Ask }, onBug = { window = HelpWindow.Bug })
        }
        Notice(
            bugReference?.let { stringResource(Res.string.appHelp__bugSent, it) },
            onShown = { bugReference = null },
            Modifier.align(Alignment.BottomCenter),
            NoticeAction(stringResource(Res.string.appHelp__view)) {
                bugReference = null
                open(SettingsPage.SupportRequests)
            },
        )
    }
    when (window) {
        HelpWindow.Ask -> AskForHelpWindow(onClose = { window = null })
        HelpWindow.Bug -> BugReportWindow(onClose = { window = null }, onSent = { bugReference = it })
        null -> Unit
    }
}

/** What works without an account; the other ways are answered in Inbox (S1-E16-75). */
@Composable
private fun VisitorRows(open: (SettingsPage) -> Unit) = SettingsGroup {
    row { SettingRow(stringResource(Res.string.appHelp__helpCenter), { open(SettingsPage.HelpCenter) }) }
    row { SettingRow(stringResource(Res.string.contact__pageName), { open(SettingsPage.ContactUs) }) }
}

/** A member's five ways, with how many answers are waiting. */
@Composable
private fun HelpRows(open: (SettingsPage) -> Unit, onAsk: () -> Unit, onBug: () -> Unit) {
    val support = LocalGhemotocBackend.current.support
    val answered = rememberAnswer { support.requests() }?.count { it.isAnswered } ?: 0
    SettingsGroup(hint = stringResource(Res.string.appSettings__answersCome, stringResource(Res.string.inbox__title))) {
        row { SettingRow(stringResource(Res.string.appHelp__helpCenter), { open(SettingsPage.HelpCenter) }) }
        row { SettingRow(stringResource(Res.string.support__list__write), onAsk) }
        row {
            SettingRow(
                stringResource(Res.string.support__list__title),
                { open(SettingsPage.SupportRequests) },
                value = if (answered == 0) null else pluralStringResource(Res.plurals.appHelp__new, answered, answered.toString()),
            )
        }
        row { SettingRow(stringResource(Res.string.trial__bugReport__title), onBug) }
        row { SettingRow(stringResource(Res.string.contact__pageName), { open(SettingsPage.ContactUs) }) }
    }
}
