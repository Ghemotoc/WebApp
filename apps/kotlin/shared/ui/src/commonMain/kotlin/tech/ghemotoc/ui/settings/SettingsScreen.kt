/*
 * Settings: the pages the app has, then what is on the website for now (APPS-ME-1; board X32).
 * Who calls it: RouteScreen, for the routes Settings and SettingsPart.
 * What it calls next: each page, the browser for the website's pages, and signing out.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.text.intl.Locale
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SectionHeading
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.home.interfaceLanguageFor
import tech.ghemotoc.ui.library.BoxRow
import tech.ghemotoc.ui.library.RowLine
import tech.ghemotoc.ui.library.RowsBox
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.accountDeletion__settings__heading
import tech.ghemotoc.ui.resources.account__settings__heading
import tech.ghemotoc.ui.resources.appProfile__accountAndData
import tech.ghemotoc.ui.resources.appProfile__onWebsite
import tech.ghemotoc.ui.resources.appProfile__opensInBrowser
import tech.ghemotoc.ui.resources.common__nav__contactUs
import tech.ghemotoc.ui.resources.common__nav__editProfile
import tech.ghemotoc.ui.resources.common__nav__guidelines
import tech.ghemotoc.ui.resources.common__nav__help
import tech.ghemotoc.ui.resources.common__nav__logOut
import tech.ghemotoc.ui.resources.common__nav__logOutFailed
import tech.ghemotoc.ui.resources.common__nav__messages
import tech.ghemotoc.ui.resources.common__nav__terms
import tech.ghemotoc.ui.resources.legal__documents__privacy__name
import tech.ghemotoc.ui.resources.notifications__emailSettings__heading
import tech.ghemotoc.ui.resources.people__settings__blockedHeading
import tech.ghemotoc.ui.resources.privacy__settings__heading
import tech.ghemotoc.ui.resources.settingsReading__chapters__heading
import tech.ghemotoc.ui.signin.legalPage
import tech.ghemotoc.ui.stories.ForwardArrow
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The list. @param modifier size and padding from the frame. */
@Composable
fun SettingsScreen(modifier: Modifier = Modifier) {
    val session = LocalGhemotocBackend.current.session
    val navigator = LocalAppNavigator.current
    val signInState by session.signInState.collectAsState(SignInState.Checking)
    // Nothing here is for a visitor: after logging out the Profile tab shows the ways in.
    LaunchedEffect(signInState) { if (signInState == SignInState.SignedOut) navigator.back() }
    SettingsFrame(stringResource(Res.string.account__settings__heading), modifier) {
        PagesBox()
        SectionHeading(
            stringResource(Res.string.appProfile__onWebsite, GhemotocBrand.siteDomain),
            Modifier.padding(top = GhemotocSpace.small),
        )
        WebsiteBox()
        HintLine(stringResource(Res.string.appProfile__opensInBrowser))
        LogOut()
    }
}

/** One page of Settings. @param page which one. */
@Composable
fun SettingsPartScreen(page: SettingsPage, modifier: Modifier = Modifier) {
    when (page) {
        SettingsPage.EditProfile -> EditProfileScreen(modifier)
        SettingsPage.Reading -> ReadingLookScreen(modifier)
        SettingsPage.Notifications -> EmailSettingsScreen(modifier)
        SettingsPage.Privacy -> PrivacyScreen(modifier)
        SettingsPage.Messages -> MessageSettingsScreen(modifier)
        SettingsPage.BlockedAccounts -> BlockedAccountsScreen(modifier)
        SettingsPage.DeleteAccount -> DeleteAccountScreen(modifier)
    }
}

/** A row of the first box. */
private class PageRow(val page: SettingsPage, val icon: ImageVector, val title: StringResource)

private val pageRows = listOf(
    PageRow(SettingsPage.EditProfile, GhemotocIcons.Pen, Res.string.common__nav__editProfile),
    PageRow(SettingsPage.Reading, GhemotocIcons.Book, Res.string.settingsReading__chapters__heading),
    PageRow(SettingsPage.Notifications, GhemotocIcons.Bell, Res.string.notifications__emailSettings__heading),
    PageRow(SettingsPage.Privacy, GhemotocIcons.Shield, Res.string.privacy__settings__heading),
    PageRow(SettingsPage.Messages, GhemotocIcons.Messages, Res.string.common__nav__messages),
    PageRow(SettingsPage.BlockedAccounts, GhemotocIcons.Block, Res.string.people__settings__blockedHeading),
    PageRow(SettingsPage.DeleteAccount, GhemotocIcons.Bin, Res.string.accountDeletion__settings__heading),
)

/** The pages in the app. */
@Composable
private fun PagesBox() {
    val navigator = LocalAppNavigator.current
    RowsBox {
        pageRows.forEachIndexed { index, row ->
            if (index > 0) RowLine()
            BoxRow(
                row.icon,
                stringResource(row.title),
                onClick = { navigator.open(AppRoute.SettingsPart(row.page)) },
                end = { ForwardArrow() },
            )
        }
    }
}

/** A row of the second box. */
private class WebsiteRow(val address: String, val icon: ImageVector, val title: StringResource)

/**
 * The website's pages, in the app's language where the address carries one (LANG-1): the legal
 * pages and Settings pick the reader's language by themselves.
 */
private fun websiteRows(isRomanian: Boolean): List<WebsiteRow> {
    val site = GhemotocBrand.siteUrl
    val inLanguage = if (isRomanian) "$site/ro" else site
    return listOf(
        WebsiteRow("$site/settings", GhemotocIcons.Person, Res.string.appProfile__accountAndData),
        WebsiteRow("$inLanguage/help", GhemotocIcons.Info, Res.string.common__nav__help),
        WebsiteRow("$inLanguage/contact", GhemotocIcons.Mail, Res.string.common__nav__contactUs),
        WebsiteRow(legalPage("terms"), GhemotocIcons.Document, Res.string.common__nav__terms),
        WebsiteRow(legalPage("privacy"), GhemotocIcons.Lock, Res.string.legal__documents__privacy__name),
        WebsiteRow(legalPage("guidelines"), GhemotocIcons.People, Res.string.common__nav__guidelines),
    )
}

/** What opens in the browser until the app has it. */
@Composable
private fun WebsiteBox() {
    val browser = LocalUriHandler.current
    val isRomanian = interfaceLanguageFor(Locale.current.language) == "ro"
    RowsBox {
        websiteRows(isRomanian).forEachIndexed { index, row ->
            if (index > 0) RowLine()
            BoxRow(row.icon, stringResource(row.title), onClick = { browser.openUri(row.address) })
        }
    }
}

/** Log out, and what to do when it didn't work. */
@Composable
private fun LogOut() {
    val session = LocalGhemotocBackend.current.session
    val scope = rememberCoroutineScope()
    var isLeaving by remember { mutableStateOf(false) }
    var hasFailed by remember { mutableStateOf(false) }
    QuietButton(
        stringResource(Res.string.common__nav__logOut),
        onClick = {
            isLeaving = true
            scope.launch {
                hasFailed = session.signOut() is DataResult.Failure
                isLeaving = false
            }
        },
        Modifier.fillMaxWidth().padding(top = GhemotocSpace.large),
        isResting = isLeaving,
    )
    if (hasFailed) ProblemLine(stringResource(Res.string.common__nav__logOutFailed))
}
