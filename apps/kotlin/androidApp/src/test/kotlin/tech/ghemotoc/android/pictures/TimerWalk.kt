/*
 * Sets and runs the writing timer in the real editor (S1-E16-82): a wrong number, a countdown with a
 * word target, the words that count, a pause, the result and the cross; then what it looks like on
 * other screens.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over OneChapterAccount, and the fingers of EditorWalk.
 */
package tech.ghemotoc.android.pictures

import kotlin.test.assertEquals
import kotlin.test.assertNull
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.TimerSettings
import tech.ghemotoc.data.TimerStatus
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val START = "The lift stopped."

/** Opens the editor as [shot] says. */
private fun openEditor(shot: Shot): Pair<OpenApp, GhemotocBackend> {
    val account = OneChapterAccount()
    val backend = GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account, tables = account)
    return openApp(shot.copy(tab = TopLevelDestination.Write, route = AppRoute.ChapterEditor("c4")), backend) to backend
}

/** The whole walk; each step fails with its own words. */
fun walkWithTheTimer() {
    val (app, backend) = openEditor(Shot("timer-walk"))
    val timer = backend.writingDesk.timer
    app.waitFor("the chapter") { app.shows("Chapter text") }

    // The row fits itself to the page, so it comes with the page's measuring: lookFor() measures.
    // Step 1: a wrong number starts nothing and says what to write.
    app.press("More options")
    app.press("Timer")
    app.savePicture("timer-window")
    app.type("200", "Minutes")
    app.press("Start")
    app.waitFor("the problem") { app.shows("Write a number from 1 to 180.") }
    app.savePicture("timer-window-wrong")
    assertNull(timer.page.value.clock)

    // Step 2: 15 minutes and 5 words, counted from the words that are there already.
    app.type("15", "Minutes")
    app.type("5", "Word target")
    app.press("Start")
    app.lookFor("the row") { app.shows("0 of 5 words") }
    assertEquals(TimerSettings(minutes = 15, wordTarget = 5), timer.page.value.clock?.settings)
    app.type("$START Again and")
    app.lookFor("two words") { app.shows("2 of 5 words") }
    app.savePicture("timer-writing")
    app.type("$START Again and then on seven")
    app.lookFor("the target") { app.shows("Target reached") }

    // Step 3: a pause, going on, and the result.
    app.press("Pause")
    app.lookFor("the pause") { app.shows("Paused") }
    app.press("Continue")
    app.press("Stop")
    app.lookFor("the result") { app.shows("5 words written") }
    assertEquals(TimerStatus.ENDED, timer.page.value.clock?.status)
    app.press("Close the timer")
    app.lookFor("no row") { !app.shows("5 words written") }
    app.close()
}

/** The row on a tablet, with very large text on a small phone, and in the longest languages. */
fun timerOnOtherScreens() {
    listOf(
        Shot("timer-tablet", device = Device.Tablet),
        Shot("timer-upright", device = Device.UprightTablet),
        Shot("timer-large", device = Device.SmallPhone, textSize = 2f),
        Shot("timer-night-de", device = Device.PhoneNight, language = "de"),
        Shot("timer-small-fr", device = Device.SmallPhone, language = "fr"),
    ).forEach { shot ->
        val (app, backend) = openEditor(shot)
        letItSettle()
        backend.writingDesk.timer.start(TimerSettings(minutes = 25, wordTarget = 500))
        letItSettle()
        app.savePicture(shot.name)
        backend.writingDesk.timer.stop()
        letItSettle()
        app.savePicture("${shot.name}-result")
        app.close()
    }
}
