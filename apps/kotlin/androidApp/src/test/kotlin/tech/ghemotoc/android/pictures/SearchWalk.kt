/*
 * Searches the way a finger does: nothing changes while someone types, only after Search (S1-E5-28;
 * Robert, 25 Dec 2026).
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over the recorded answers.
 */
package tech.ghemotoc.android.pictures

import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import tech.ghemotoc.android.signin.FakeAuth
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val SEARCH = "Search"
private const val CLEAR = "Clear the search"

/** The two kinds of search: one asks the database, the Help center looks through what it has. */
internal fun walkThroughSearch() {
    searchStories()
    searchHelp()
}

/** The Search page keeps its first page until Search is pressed. */
private fun searchStories() {
    val database = SampleDatabase("teacher", live = null)
    val app = openApp(Shot("search-walk", route = AppRoute.Search), backendOver(database))

    // Step 1: half a word asks the database nothing; no answer is recorded for it, so a call would be missed.
    app.typeWords("sa")
    assertTrue(app.shows("Browse"), "The first page stays while someone types")
    assertEquals(emptySet(), database.missing, "Typing asked the database")

    // Step 2: the button on the page searches, as the keyboard's Search key does.
    app.typeWords("salt")
    app.tapOn(SEARCH)
    app.waitFor("the results") { app.shows("Filter") }

    // Step 3: an emptied field brings the first page back.
    app.tapOn(CLEAR)
    assertTrue(app.shows("Browse"), "An empty field shows the first page")
    app.close()
}

/** The Help center keeps its topics until Search is pressed. */
private fun searchHelp() {
    val help = Shot("help-walk", TopLevelDestination.Profile, AppRoute.SettingsPart(SettingsPage.HelpCenter))
    val app = openApp(help, backendOver(SampleDatabase("settings-pages", live = null)))
    app.typeWords("chapter")
    assertTrue(app.shows("Topics"), "The topics stay while someone types")
    app.tapOn(SEARCH)
    assertFalse(app.shows("Topics"), "Search shows what was found")
    app.tapOn(CLEAR)
    assertTrue(app.shows("Topics"), "An empty field shows the topics")
    app.close()
}

/** The app of a signed-in member over [database]. */
private fun backendOver(database: SampleDatabase): GhemotocBackend =
    GhemotocBackend.forTesting(FixedSession(isSignedIn = true), database, files = SamplePhotos, tables = database, auth = FakeAuth())
