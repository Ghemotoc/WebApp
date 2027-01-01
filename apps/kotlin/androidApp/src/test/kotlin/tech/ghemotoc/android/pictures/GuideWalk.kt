/*
 * Opens the sample of a guide's exercise and closes it again (S1-E16-45).
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() on the guide with every block in answers/teacher.json.
 */
package tech.ghemotoc.android.pictures

import kotlin.test.assertFalse
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute

private const val SEE_SAMPLE = "See how I did it"
private const val SAMPLE = "\"I can count.\""

/** The sample is closed at first, so that nobody reads it before writing. */
fun openTheSampleOfAnExercise() {
    val database = SampleDatabase("teacher", null, emptyMap())
    val backend = GhemotocBackend.forTesting(FixedSession(isSignedIn = true), database, files = SamplePhotos, tables = database)
    val app = openApp(Shot("guide-sample", route = AppRoute.Guide("same-person"), device = Device.TallPhone), backend)
    app.measureParts()
    app.lookFor("the exercise") { app.shows(SEE_SAMPLE) && app.shows("Keep her voice.") }
    assertFalse(app.shows(SAMPLE), "The sample is open before anyone asked for it")
    app.tapOn(SEE_SAMPLE)
    app.lookFor("the sample") { app.shows(SAMPLE) }
    app.tapOn(SEE_SAMPLE)
    app.lookFor("the closed sample") { !app.shows(SAMPLE) }
    app.close()
}
