/*
 * The Write tab until the app has its own editor (APPS-SHOTS-1): it says where writing happens
 * and opens it, so the tab is never an empty page.
 * Who calls it: TabRoot.
 * What it calls next: the website's Write page in the browser, or the routes Join, LogIn
 * and Guides.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PageTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__editorOnWebsite
import tech.ghemotoc.ui.resources.appWrite__openEditor
import tech.ghemotoc.ui.resources.appWrite__sameAccount
import tech.ghemotoc.ui.resources.common__nav__write
import tech.ghemotoc.ui.resources.guides__guides__title
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The tab. @param modifier size and padding from the frame. */
@Composable
fun WriteRoot(modifier: Modifier = Modifier) {
    val signInState by LocalGhemotocBackend.current.session.signInState.collectAsState(SignInState.Checking)
    ListPage(modifier, bar = { PageTitle(stringResource(Res.string.common__nav__write)) }) {
        // The saved session is read in a moment; nothing flashes meanwhile.
        if (signInState != SignInState.Checking) {
            Column {
                Box(Modifier.weight(1f)) { StartPage { EditorElsewhere(isMember = signInState == SignInState.SignedIn) } }
                GuidesRow()
            }
        }
    }
}

/** The way to the writing guides, at the foot of the page. */
@Composable
private fun GuidesRow() {
    val navigator = LocalAppNavigator.current
    PageSection(top = GhemotocSpace.none) {
        LastRow { SettingRow(stringResource(Res.string.guides__guides__title), { navigator.open(AppRoute.Guides) }) }
    }
}

/** Where the editor is until the app has its own, and the way there or the ways in. */
@Composable
private fun EditorElsewhere(isMember: Boolean) {
    val browser = LocalUriHandler.current
    val title = stringResource(Res.string.appWrite__editorOnWebsite, GhemotocBrand.siteDomain)
    val line = if (isMember) stringResource(Res.string.appWrite__sameAccount) else null
    StartMessage(title, line, isWholePage = true) {
        if (isMember) {
            ButtonGroup {
                MainButton(
                    stringResource(Res.string.appWrite__openEditor),
                    onClick = { browser.openUri("${GhemotocBrand.siteUrl}/write") },
                )
            }
        } else {
            JoinOrLogIn()
        }
    }
}
