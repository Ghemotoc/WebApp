/*
 * The Profile tab: the way in for a visitor, the member's own page for a member (APPS-3f and
 * APPS-ME-1; boards X01 and X30).
 * Who calls it: TabRoot.
 * What it calls next: the routes Join, LogIn and Settings, and MyProfilePage.
 */
package tech.ghemotoc.ui.profile

import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PageTitle
import tech.ghemotoc.ui.components.PullToRefresh
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RefreshOnReturn
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__settings__groups__profile
import tech.ghemotoc.ui.resources.account__settings__heading
import tech.ghemotoc.ui.resources.appSignIn__welcome__readMore
import tech.ghemotoc.ui.resources.appSignIn__welcome__talk
import tech.ghemotoc.ui.resources.appSignIn__welcome__writeMore
import tech.ghemotoc.ui.resources.common__nav__logIn
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The tab. @param modifier size and padding from the frame. */
@Composable
fun ProfileRoot(modifier: Modifier = Modifier) {
    val session = LocalGhemotocBackend.current.session
    val signInState by session.signInState.collectAsState(SignInState.Checking)
    val title = stringResource(Res.string.account__settings__groups__profile)
    when (signInState) {
        // The saved session is read in a moment; nothing flashes meanwhile.
        SignInState.Checking -> ListPage(modifier, bar = { PageTitle(title) }) {}
        // The same gear as a member's: language, night, Help and the legal pages need no account (S1-E16-75).
        SignInState.SignedOut -> ListPage(
            modifier,
            bar = { PageTitle(stringResource(Res.string.common__nav__logIn), action = { SettingsButton() }) },
        ) {
            StartPage { Welcome() }
        }
        SignInState.SignedIn -> MemberPage(title, modifier)
    }
}

/** The member's own page, under its bar with Settings. */
@Composable
private fun MemberPage(title: String, modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val loader = viewModel(key = "profile") { ProfileViewModel(backend) }.loader
    val state by loader.state.collectAsStateWithLifecycle()
    val isRefreshing by loader.isRefreshing.collectAsStateWithLifecycle()
    // Back from Edit profile, the names and the headline may have changed.
    RefreshOnReturn(loader)
    ListPage(
        modifier,
        bar = { PageTitle(title, action = { SettingsButton() }) },
        pull = PullToRefresh(isRefreshing, loader::refresh),
    ) {
        ListPageState(state, title, loader::tryAgain, { MyProfileSkeleton() }, { JoinOrLogIn() }) { profile ->
            PageList { item(key = "profile") { PageSection(top = GhemotocSpace.section) { MyProfilePage(profile) } } }
        }
    }
}

/** The gear on the title's band: Settings opens even while the page itself can't load. */
@Composable
private fun SettingsButton() {
    val navigator = LocalAppNavigator.current
    val name = stringResource(Res.string.account__settings__heading)
    IconButton(GhemotocIcons.Settings, name, onClick = { navigator.open(AppRoute.Settings) })
}

/** The headline, one line a sentence, and the two ways in. */
@Composable
private fun Welcome() {
    val lines = listOf(
        Res.string.appSignIn__welcome__readMore,
        Res.string.appSignIn__welcome__writeMore,
        Res.string.appSignIn__welcome__talk,
    )
    StartMessage(lines.map { stringResource(it) }.joinToString("\n"), tile = GhemotocIcons.Profile) { JoinOrLogIn() }
}
