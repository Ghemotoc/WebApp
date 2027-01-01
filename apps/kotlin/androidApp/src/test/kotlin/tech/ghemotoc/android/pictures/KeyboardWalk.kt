/*
 * The tabs while somebody types (S1-E16-56): they go when the keyboard opens, so they don't stand on
 * top of it, and come back when it closes.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() on Search.
 */
package tech.ghemotoc.android.pictures

import kotlin.test.assertFalse
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute

/** About as tall as Android's own keyboard, in pixels. */
private const val KEYBOARD = 700

/** Opens and closes the keyboard on Search. */
internal fun walkWithTheKeyboard() {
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
