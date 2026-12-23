/*
 * The Profile tab's first page until the profile itself is built: the way in for a visitor, and
 * the way out for a member (APPS-3f; board X01 for the visitor).
 * Who calls it: TabRoot.
 * What it calls next: the routes Join and LogIn, and SessionRepository.signOut().
 *
 * The Profile builder replaces the member's part and keeps Log out in Settings.
 */
package tech.ghemotoc.ui.profile

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.components.PageTitle
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.StatusBarStrip
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__settings__groups__profile
import tech.ghemotoc.ui.resources.appSignIn__welcome__readMore
import tech.ghemotoc.ui.resources.appSignIn__welcome__talk
import tech.ghemotoc.ui.resources.appSignIn__welcome__writeMore
import tech.ghemotoc.ui.resources.common__nav__logOut
import tech.ghemotoc.ui.resources.common__nav__logOutFailed
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The tab. @param modifier size and padding from the frame. */
@Composable
fun ProfileRoot(modifier: Modifier = Modifier) {
    val session = LocalGhemotocBackend.current.session
    val signInState by session.signInState.collectAsState(SignInState.Checking)
    Column(modifier.fillMaxSize().background(GhemotocTokens.colors.paper)) {
        StatusBarStrip()
        Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState())) {
            PageTitle(stringResource(Res.string.account__settings__groups__profile))
            Column(
                Modifier
                    .windowInsetsPadding(
                        WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal + WindowInsetsSides.Bottom),
                    )
                    .padding(horizontal = 16.dp, vertical = 24.dp)
                    .widthIn(max = 480.dp),
                verticalArrangement = Arrangement.spacedBy(24.dp),
            ) {
                when (signInState) {
                    // The saved session is read in a moment; nothing flashes meanwhile.
                    SignInState.Checking -> Unit
                    SignInState.SignedOut -> Welcome()
                    SignInState.SignedIn -> LogOut()
                }
            }
        }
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
                style = MaterialTheme.typography.headlineMedium,
                color = GhemotocTokens.colors.heading,
            )
        }
    }
    JoinOrLogIn()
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
        Modifier.fillMaxWidth(),
        isResting = isLeaving,
    )
    if (hasFailed) ProblemLine(stringResource(Res.string.common__nav__logOutFailed))
}
