/*
 * The Write tab until the app has its own editor (APPS-SHOTS-1): it says where writing happens
 * and opens it, so the tab is never an empty page.
 * Who calls it: TabRoot.
 * What it calls next: the website's Write page in the browser, or the routes Join and LogIn.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.unit.dp
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageFoot
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PageTitle
import tech.ghemotoc.ui.components.StatusBarStrip
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appProfile__opensInBrowser
import tech.ghemotoc.ui.resources.appWrite__editorOnWebsite
import tech.ghemotoc.ui.resources.appWrite__openEditor
import tech.ghemotoc.ui.resources.common__nav__write
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The tab. @param modifier size and padding from the frame. */
@Composable
fun WriteRoot(modifier: Modifier = Modifier) {
    val signInState by LocalGhemotocBackend.current.session.signInState.collectAsState(SignInState.Checking)
    Column(modifier.fillMaxSize().background(GhemotocTokens.colors.paper)) {
        StatusBarStrip()
        Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState())) {
            PageTitle(stringResource(Res.string.common__nav__write))
            PageSection(top = GhemotocSpace.section) {
                Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
                    PageText(stringResource(Res.string.appWrite__editorOnWebsite, GhemotocBrand.siteDomain))
                    when (signInState) {
                        // The saved session is read in a moment; nothing flashes meanwhile.
                        SignInState.Checking -> Unit
                        SignInState.SignedOut -> JoinOrLogIn()
                        SignInState.SignedIn -> OpenEditor()
                    }
                }
            }
            PageFoot()
        }
    }
}

/** The way to the website's Write page, with a line that says it leaves the app. */
@Composable
private fun OpenEditor() {
    val browser = LocalUriHandler.current
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        ButtonGroup {
            MainButton(
                stringResource(Res.string.appWrite__openEditor),
                onClick = { browser.openUri("${GhemotocBrand.siteUrl}/write") },
            )
        }
        HintLine(stringResource(Res.string.appProfile__opensInBrowser))
    }
}
