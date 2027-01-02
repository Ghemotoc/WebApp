/*
 * Settings: one list of pages, then Log out (APPS-ME-1; as one list since S1-E16-22, board X32).
 * Who calls it: RouteScreen, for the routes Settings and SettingsPart.
 * What it calls next: each page, and signing out.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.RowTo
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.decisions.ReportQuestions
import tech.ghemotoc.ui.decisions.ReportsScreen
import tech.ghemotoc.ui.firstchoices.LikesScreen
import tech.ghemotoc.ui.help.ContactScreen
import tech.ghemotoc.ui.help.HelpCenterScreen
import tech.ghemotoc.ui.help.HelpScreen
import tech.ghemotoc.ui.help.SupportRequestsScreen
import tech.ghemotoc.ui.legal.LegalListScreen
import tech.ghemotoc.ui.menu.rememberLogOut
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.platform.rememberAppChoices
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__onboarding__settings__heading
import tech.ghemotoc.ui.resources.account__settings__heading
import tech.ghemotoc.ui.resources.appSettings__emailAndSignIn
import tech.ghemotoc.ui.resources.appSettings__helpAndSupport
import tech.ghemotoc.ui.resources.appSettings__reading
import tech.ghemotoc.ui.resources.appearance__eyebrow
import tech.ghemotoc.ui.resources.common__language__settingsHeading
import tech.ghemotoc.ui.resources.common__nav__logOut
import tech.ghemotoc.ui.resources.common__nav__logOutFailed
import tech.ghemotoc.ui.resources.common__nav__messages
import tech.ghemotoc.ui.resources.dataExport__settings__heading
import tech.ghemotoc.ui.resources.dataRequests__mine__heading
import tech.ghemotoc.ui.resources.legal__sideHeading
import tech.ghemotoc.ui.resources.notifications__emailSettings__heading
import tech.ghemotoc.ui.resources.privacy__settings__heading
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The list. @param modifier size and padding from the frame. */
@Composable
fun SettingsScreen(modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val session = backend.session
    val navigator = LocalAppNavigator.current
    val signInState by session.signInState.collectAsState(SignInState.Checking)
    // After logging out, the page under this one shows the ways in.
    var wasMember by rememberSaveable { mutableStateOf(false) }
    LaunchedEffect(signInState) {
        if (signInState == SignInState.SignedIn) wasMember = true
        if (signInState == SignInState.SignedOut && wasMember) navigator.back()
    }
    SettingsFrame(stringResource(Res.string.account__settings__heading), modifier) {
        if (signInState == SignInState.SignedOut) {
            // A tablet's menu opens this page for a visitor too (S1-E16-53).
            PageList(pagesForVisitors)
        } else {
            // First, like on the website: somebody waits for the answer.
            ReportQuestions()
            // Almost nobody has a data request, so its row is there only with one (S1-E16-100).
            val hasRequests = !rememberAnswer { backend.dataRequests.requests() }.isNullOrEmpty()
            PageList(listedPages.filter { (page, _) -> hasRequests || page != SettingsPage.DataRequests })
            LogOut()
        }
    }
}

/** One page of Settings. @param page which one. */
@Composable
fun SettingsPartScreen(page: SettingsPage, modifier: Modifier = Modifier) {
    when (page) {
        SettingsPage.EditProfile -> EditProfileScreen(modifier)
        SettingsPage.EmailAndSignIn -> EmailAndSignInScreen(modifier)
        SettingsPage.ChangeEmail -> ChangeEmailScreen(modifier)
        SettingsPage.Appearance -> AppearanceScreen(modifier)
        SettingsPage.Reading -> ReadingLookScreen(modifier)
        SettingsPage.Notifications -> EmailSettingsScreen(modifier)
        SettingsPage.Privacy -> PrivacyScreen(modifier)
        SettingsPage.ReportsAndDecisions -> ReportsScreen(modifier)
        SettingsPage.Messages -> MessageSettingsScreen(modifier)
        SettingsPage.BlockedAccounts -> BlockedAccountsScreen(modifier)
        SettingsPage.Likes -> LikesScreen(modifier)
        SettingsPage.Language -> LanguageScreen(modifier)
        SettingsPage.StoryLanguages -> StoryLanguagesScreen(modifier)
        SettingsPage.DownloadData -> DownloadDataScreen(modifier)
        SettingsPage.DataRequests -> DataRequestsScreen(modifier)
        SettingsPage.Help -> HelpScreen(modifier)
        SettingsPage.HelpCenter -> HelpCenterScreen(modifier)
        SettingsPage.SupportRequests -> SupportRequestsScreen(modifier)
        SettingsPage.ContactUs -> ContactScreen(modifier)
        SettingsPage.Legal -> LegalListScreen(modifier)
        SettingsPage.DeleteAccount -> DeleteAccountScreen(modifier)
    }
}

/**
 * The pages, in the order of the board. Edit profile opens from the profile itself, blocked accounts
 * from Privacy and Messages, and deleting the account from Email and sign-in.
 */
private val listedPages: List<Pair<SettingsPage, StringResource>> = listOf(
    SettingsPage.EmailAndSignIn to Res.string.appSettings__emailAndSignIn,
    SettingsPage.Notifications to Res.string.notifications__emailSettings__heading,
    SettingsPage.Privacy to Res.string.privacy__settings__heading,
    SettingsPage.Messages to Res.string.common__nav__messages,
    SettingsPage.Appearance to Res.string.appearance__eyebrow,
    SettingsPage.Reading to Res.string.appSettings__reading,
    SettingsPage.Likes to Res.string.account__onboarding__settings__heading,
    SettingsPage.Language to Res.string.common__language__settingsHeading,
    SettingsPage.DownloadData to Res.string.dataExport__settings__heading,
    SettingsPage.DataRequests to Res.string.dataRequests__mine__heading,
    SettingsPage.Help to Res.string.appSettings__helpAndSupport,
    SettingsPage.Legal to Res.string.legal__sideHeading,
)

/** The pages that need no account. */
private val pagesForVisitors: List<Pair<SettingsPage, StringResource>> = listedPages.filter { (page, _) ->
    page in setOf(SettingsPage.Appearance, SettingsPage.Reading, SettingsPage.Language, SettingsPage.Help, SettingsPage.Legal)
}

/** The rows of [pages], some with what is set now. */
@Composable
private fun PageList(pages: List<Pair<SettingsPage, StringResource>>) {
    val navigator = LocalAppNavigator.current
    val backend = LocalGhemotocBackend.current
    val look = stringResource(lookName(rememberAppChoices().look))
    val language = appLanguageName(interfaceLanguage())
    val audience = rememberAnswer { backend.memberSettings.messages() }?.let { stringResource(messageAudienceName(it.audience)) }
    SettingsGroup {
        pages.forEach { (page, title) ->
            row {
                RowTo(AppRoute.SettingsPart(page)) {
                    SettingRow(
                        stringResource(title),
                        onOpen = { navigator.open(AppRoute.SettingsPart(page)) },
                        value = when (page) {
                            SettingsPage.Messages -> audience
                            SettingsPage.Appearance -> look
                            SettingsPage.Language -> language
                            else -> null
                        },
                    )
                }
            }
        }
    }
}

/** Log out, and what to do when it didn't work. */
@Composable
private fun LogOut() {
    val action = rememberLogOut()
    if (action.hasFailed) ProblemLine(stringResource(Res.string.common__nav__logOutFailed))
    ButtonGroup(Modifier.padding(top = GhemotocSpace.large)) {
        QuietButton(
            stringResource(Res.string.common__nav__logOut),
            onClick = action::logOut,
            isResting = action.isBusy,
        )
    }
}
