/*
 * Searches the way a finger does: only matching tags change while someone types; the results come
 * after Search (S1-E5-28; Robert, 25 Dec 2026; S1-E16-112).
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over the recorded answers.
 */
package tech.ghemotoc.android.pictures

import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsProperties
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import tech.ghemotoc.android.signin.FakeAuth
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val SEARCH = "Search"
private const val LARGEST = 2f
private const val CLEAR = "Clear the search"

/** The two kinds of search: one asks the database, the Help center looks through what it has. */
internal fun walkThroughSearch() {
    searchStories()
    searchHelp()
    theFieldKeepsToOneLineInLargeText()
}

/** In large text the empty field shows one word, and screen readers still say the whole example. */
private fun theFieldKeepsToOneLineInLargeText() {
    val shot = Shot("search-walk", route = AppRoute.Search, language = "de", device = Device.SmallPhone, textSize = LARGEST)
    val app = openApp(shot, backendOver(SampleDatabase("teacher", live = null)))
    fun field() = app.nodes.first { SemanticsActions.SetText in it.config }
    assertTrue("Schlagwörter" in field().config[SemanticsProperties.ContentDescription].joinToString(), "The example is spoken")
    // The field gets its height once it is drawn.
    app.savePicture("search-empty-de-largest-small")
    val empty = field().boundsInWindow.height
    app.typeWords("salz")
    assertEquals(field().boundsInWindow.height, empty, "The empty field is as tall as one typed word")
    app.close()
}

/** The Search page keeps its first page until Search is pressed. */
private fun searchStories() {
    val database = SampleDatabase("teacher", live = null)
    val app = openApp(Shot("search-walk", route = AppRoute.Search), backendOver(database))

    // Step 1: half a word asks for tag names only (S1-E16-112); any other question has no recorded
    // answer here, so it would be missed.
    app.typeWords("sa")
    app.waitFor("the matching tags") { app.showsPart("#sad endings") }
    assertTrue(app.shows("Browse"), "The first page stays while someone types")
    assertEquals(emptySet(), database.missing, "Typing asked for more than tags")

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
