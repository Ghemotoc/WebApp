/*
 * A phone's tabs with icons only (S1-E16-60): what a screen reader hears, the word under a held finger,
 * and the words that come when the finger pulls past the page's end. It takes the pictures too.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over the sample answers.
 */
package tech.ghemotoc.android.pictures

import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.SemanticsNode
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import kotlin.test.assertEquals
import kotlin.test.assertTrue
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.navigation.TopLevelDestination

/** Long enough for the words, which need 48 after the page's end. */
private const val FAR = 160

/** Too short for them. */
private const val SHORT = 50
private const val LARGEST_TEXT = 2f

private fun open(shot: Shot, isSignedIn: Boolean = true): OpenApp {
    val database = SampleDatabase(if (isSignedIn) "teacher" else "visitor", live = null)
    return openApp(shot, GhemotocBackend.forTesting(FixedSession(isSignedIn), database, files = SamplePhotos, tables = database)).also { it.measureParts() }
}

private fun OpenApp.tabs(): List<SemanticsNode> = controls.filter { it.config.getOrNull(SemanticsProperties.Role) == Role.Tab }.takeLast(TopLevelDestination.entries.size)

private fun OpenApp.tabNames(): List<String> = tabs().map { it.config[SemanticsProperties.ContentDescription].single() }

/** How high the bar is, in dp. */
private fun OpenApp.barHeight(): Float = tabs().first().let { it.size.height / it.layoutInfo.density.density }

/** Everything about the tabs, in one go. */
internal fun walkThroughTheTabs() {
    eachTabIsReadWithItsName()
    aHeldFingerShowsTheWord()
    theWordsComeAtTheEndOfThePage()
    theWordsGoWithAnotherTab()
    picturesOfTheTabs()
}

private fun eachTabIsReadWithItsName() {
    val app = open(Shot("tabs", TopLevelDestination.Library))
    assertEquals(listOf("Home", "Library", "Write", "Profile"), app.tabNames())
    assertEquals(listOf(false, true, false, false), app.tabs().map { it.config[SemanticsProperties.Selected] })
    assertEquals(56f, app.barHeight())
    assertEquals(1, app.tabs().map { it.size.width }.distinct().size, "The tabs share the width.")
    app.close()
    val visitor = open(Shot("tabs"), isSignedIn = false)
    visitor.lookFor("the visitor's tab") { visitor.tabNames().last() == "Log in" }
    visitor.close()
}

private fun aHeldFingerShowsTheWord() {
    val app = open(Shot("tabs"))
    app.hold("Write") {
        app.savePicture("tabs-held")
        assertTrue(app.nodes.any { node -> node.config.getOrNull(SemanticsProperties.Text).orEmpty().any { it.text == "Write" } }, "No word over the held tab.")
    }
    assertEquals(listOf(true, false, false, false), app.tabs().map { it.config[SemanticsProperties.Selected] }, "A held tab must not open.")
    app.close()
}

private fun theWordsComeAtTheEndOfThePage() {
    val app = open(Shot("tabs"))
    app.swipeUp(SHORT)
    assertEquals(56f, app.barHeight(), "The page isn't at its end yet.")
    // The jump to the foot counts as a long pull, so the finger goes back a little and returns.
    app.scrollToFoot()
    app.swipeUp(-SHORT)
    app.swipeUp(SHORT)
    app.swipeUp(SHORT)
    assertEquals(56f, app.barHeight(), "A short pull shows nothing.")
    app.swipeUp(FAR)
    assertEquals(64f, app.barHeight())
    app.savePicture("tabs-words-home")
    app.swipeUp(-FAR)
    assertEquals(56f, app.barHeight(), "Scrolling up takes the words away.")
    app.close()
}

private fun theWordsGoWithAnotherTab() {
    val app = open(Shot("tabs", TopLevelDestination.Library))
    app.scrollToFoot()
    app.swipeUp(FAR)
    assertEquals(64f, app.barHeight())
    app.savePicture("tabs-words-library")
    app.tapOn("Profile")
    assertEquals(56f, app.barHeight())
    app.close()
}

private fun picturesOfTheTabs() {
    listOf(
        Shot("tabs-day", TopLevelDestination.Write),
        Shot("tabs-night", TopLevelDestination.Library, device = Device.PhoneNight),
        Shot("tabs-largest", TopLevelDestination.Home, device = Device.SmallPhone, textSize = LARGEST_TEXT, language = "de"),
    ).forEach { shot ->
        val app = open(shot)
        app.savePicture(shot.name)
        app.scrollToFoot()
        app.swipeUp(FAR)
        assertTrue(app.barHeight() >= 64f, "No words on ${shot.name}.")
        app.savePicture("${shot.name}-words")
        app.close()
    }
}
