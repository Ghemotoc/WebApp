/*
 * Whether the reader of a Help page is a visitor (S1-E16-75). Asking for help in the app, the list of
 * requests and a bug report need an account, because their answers come to Inbox: the database refuses
 * them without one, and the website shows them to members only.
 * Who calls it: Help and support, Contact us and the Ask for help button.
 * What it calls next: the saved session.
 */
package tech.ghemotoc.ui.help

import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.data.LocalGhemotocBackend

/** True once it's known that nobody is logged in. */
@Composable
internal fun isVisitor(): Boolean {
    val session = LocalGhemotocBackend.current.session
    val signInState by session.signInState.collectAsState(SignInState.Checking)
    return signInState == SignInState.SignedOut
}
