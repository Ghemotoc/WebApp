/*
 * Logs out with pages open and looks for them as the next person on the phone (S1-E16-92).
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over an account that can leave.
 */
package tech.ghemotoc.android.pictures

import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SessionRepository
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.navigation.AppRoute

private const val CLEAR = "Clear the search"
private const val WORDS = "salt"

/** A member who can log out while the app is open. */
private class LeavingSession : SessionRepository {
    override val signInState = MutableStateFlow(SignInState.SignedIn)
    override val accountKey: String? get() = "lia".takeIf { signInState.value == SignInState.SignedIn }

    override suspend fun signOut(): DataResult<Unit> {
        signInState.value = SignInState.SignedOut
        return DataResult.Success(Unit)
    }
}

/** On a phone, with its tabs, and on a tablet, with its menu and columns. */
internal fun walkPastALogOut() {
    leaveAndLook(Shot("log-out", route = AppRoute.Search))
    leaveAndLook(Shot("log-out-tablet", route = AppRoute.Search, device = Device.Tablet))
}

/** A search is open under Home and another page in the Library; after the log-out both are gone. */
private fun leaveAndLook(shot: Shot) {
    val session = LeavingSession()
    val database = SampleDatabase("teacher", live = null)
    val app = openApp(shot, GhemotocBackend.forTesting(session, database, files = SamplePhotos, tables = database))

    // Step 1: a search stays open under Home, as it should for the same member.
    app.typeAndSend(WORDS)
    app.waitFor("the results") { app.shows(CLEAR) }
    app.tapOn("Library")
    app.measureParts()
    app.tapOn("Write")
    app.measureParts()

    // Step 2: the member leaves. The same place stays open, at its start.
    session.signInState.value = SignInState.SignedOut
    letItSettle()
    app.measureParts()
    app.waitFor("the way in") { app.shows("Log in") }
    app.savePicture("${shot.name}-write")

    // Step 3: the next person opens the tabs and looks in Search.
    app.tapOn("Library")
    assertFalse(app.shows("Following"), "The Library is still the last person's")
    app.tapOn("Home")
    app.measureParts()
    assertFalse(app.shows(CLEAR), "The last person's search is still open")
    app.savePicture("${shot.name}-home")
    app.tapOn("Search")
    app.measureParts()
    assertFalse(app.showsPart(WORDS), "The last person's words are still in Search")
    assertTrue(app.shows("Browse"), "Search starts at its first page")
    app.close()
}
