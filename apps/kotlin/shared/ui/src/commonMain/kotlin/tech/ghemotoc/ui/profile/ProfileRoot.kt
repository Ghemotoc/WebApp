/*
 * The Profile tab: the way in for a visitor, the member's own page for a member (APPS-3f and
 * APPS-ME-1; boards X01 and X30).
 * Who calls it: TabRoot.
 * What it calls next: the routes Join, LogIn and Settings, and MyProfilePage.
 */
package tech.ghemotoc.ui.profile

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Text
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PageTitle
import tech.ghemotoc.ui.components.StatusBarStrip
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.LibraryPage
import tech.ghemotoc.ui.library.RefreshOnReturn
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__settings__groups__profile
import tech.ghemotoc.ui.resources.account__settings__heading
import tech.ghemotoc.ui.resources.appSignIn__welcome__readMore
import tech.ghemotoc.ui.resources.appSignIn__welcome__talk
import tech.ghemotoc.ui.resources.appSignIn__welcome__writeMore
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The tab. @param modifier size and padding from the frame. */
@Composable
fun ProfileRoot(modifier: Modifier = Modifier) {
    val session = LocalGhemotocBackend.current.session
    val signInState by session.signInState.collectAsState(SignInState.Checking)
    Column(modifier.fillMaxSize().background(GhemotocTokens.colors.paper)) {
        StatusBarStrip()
        when (signInState) {
            // The saved session is read in a moment; nothing flashes meanwhile.
            SignInState.Checking -> PageTitle(stringResource(Res.string.account__settings__groups__profile))
            SignInState.SignedOut -> VisitorPage()
            SignInState.SignedIn -> MemberPage()
        }
    }
}

/** The headline and the two ways in. */
@Composable
private fun VisitorPage() {
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState())) {
        PageTitle(stringResource(Res.string.account__settings__groups__profile))
        PageSection(top = GhemotocSpace.section) {
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.section)) { Welcome() }
        }
        Spacer(Modifier.height(GhemotocSpace.section))
    }
}

/** The member's own page, under its title with Settings beside it. */
@Composable
private fun MemberPage() {
    val backend = LocalGhemotocBackend.current
    val loader = viewModel(key = "profile") { ProfileViewModel(backend) }.loader
    val state by loader.state.collectAsStateWithLifecycle()
    val isRefreshing by loader.isRefreshing.collectAsStateWithLifecycle()
    // Back from Edit profile, the names and the headline may have changed.
    RefreshOnReturn(loader)
    val title = stringResource(Res.string.account__settings__groups__profile)
    PullToRefreshBox(isRefreshing, loader::refresh, Modifier.fillMaxSize()) {
        Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState())) {
            PageTitle(title, action = { SettingsButton() })
            PageSection(top = GhemotocSpace.section) {
                LibraryPage(state, title, loader::tryAgain, { MyProfileSkeleton() }, { JoinOrLogIn() }) {
                    MyProfilePage(it)
                }
            }
            Spacer(Modifier.height(GhemotocSpace.section))
        }
    }
}

/** The gear on the title's band: Settings opens even while the page itself can't load. */
@Composable
private fun SettingsButton() {
    val navigator = LocalAppNavigator.current
    IconButton(onClick = { navigator.open(AppRoute.Settings) }) {
        Icon(
            GhemotocIcons.Settings,
            contentDescription = stringResource(Res.string.account__settings__heading),
            tint = GhemotocTokens.colors.heading,
        )
    }
}

/** The headline, one line a sentence, and the two ways in. */
@Composable
private fun Welcome() {
    Column {
        val lines = listOf(
            Res.string.appSignIn__welcome__readMore,
            Res.string.appSignIn__welcome__writeMore,
            Res.string.appSignIn__welcome__talk,
        )
        lines.forEach { line ->
            Text(
                stringResource(line),
                style = GhemotocText.titlePage,
                color = GhemotocTokens.colors.heading,
            )
        }
    }
    JoinOrLogIn()
}
