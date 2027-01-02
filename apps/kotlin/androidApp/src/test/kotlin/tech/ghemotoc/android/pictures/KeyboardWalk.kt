/*
 * The tabs while somebody types (S1-E16-56): they go when the keyboard opens, so they don't stand on
 * top of it, and come back when it closes. A window over the whole screen keeps its title and its
 * buttons in sight (S1-E16-92).
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() on Search and on Write.
 */
package tech.ghemotoc.android.pictures

import kotlin.test.assertFalse
import kotlin.test.assertTrue
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination

/** About as tall as Android's own keyboard, in pixels. */
private const val KEYBOARD = 700

/** Opens and closes the keyboard on Search and in a new story, on a phone and on a tablet. */
internal fun walkWithTheKeyboard() {
    theTabsMakeRoom()
    aWindowMakesRoom(Shot("new-story-keyboard"))
    aWindowMakesRoom(Shot("new-story-keyboard-tablet", device = Device.UprightTablet))
}

/** The title and Next of a new story stay above the keyboard and under the top of the screen. */
private fun aWindowMakesRoom(shot: Shot) {
    val account = OwnStoryAccount()
    val app = openApp(shot.copy(tab = TopLevelDestination.Write), GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account, tables = account))
    listOf("New story", "Fiction", "Next").forEach { app.tapOn(it) }
    app.openKeyboard(KEYBOARD)
    app.measureParts()
    app.savePicture(shot.name)
    val title = app.headings.first().boundsInWindow
    val next = app.controls.last { nameOf(it) == "Next" }.boundsInWindow
    assertTrue(title.top >= 0f && title.height > 0f, "The title left the screen: $title")
    assertTrue(next.height > 0f && next.bottom <= app.heightInPixels - KEYBOARD, "Next stands behind the keyboard: $next")
    app.close()
}

/** The tabs go while somebody types in Search. */
private fun theTabsMakeRoom() {
    val database = SampleDatabase("teacher", live = null)
    val backend = GhemotocBackend.forTesting(FixedSession(isSignedIn = true), database, files = SamplePhotos, tables = database)
    val app = openApp(Shot("keyboard", route = AppRoute.Search), backend)
    app.lookFor("the tabs") { app.shows("Library") }
    app.openKeyboard(KEYBOARD)
    assertFalse(app.shows("Library"), "The tabs stand on top of the keyboard.")
    app.savePicture("search-keyboard")
    app.openKeyboard(0)
    app.lookFor("the tabs again") { app.shows("Library") }
    app.close()
}
