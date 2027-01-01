/*
 * Bends a foldable phone like a book while a forum is open (S1-E16-39): the thread stands beside its
 * list, Back closes it, and laying the phone flat or bending it again keeps the same thread open.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over the answers of forums.json; the fingers of EditorWalk.kt.
 */
package tech.ghemotoc.android.pictures

import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute

private const val FIRST_THREAD = "How Writing help works"
private const val SECOND_THREAD = "Is present tense harder to keep up?"

/** What only the list has. */
private const val ONLY_IN_LIST = "New thread"

/** What only an open thread has. */
private const val ONLY_IN_THREAD = "Reply"

/** How many controls with this name are on screen. */
private fun OpenApp.countOf(name: String): Int {
    measureParts()
    return nodes.count { it.config.getOrNull(SemanticsProperties.ContentDescription) == listOf(name) }
}

/** Whether a row that is marked as the open one holds [words]. */
private fun OpenApp.isMarked(words: String): Boolean =
    nodes.any { node ->
        val texts = node.config.getOrNull(SemanticsProperties.Text).orEmpty().map { it.text.withPlainSpaces() }
        node.config.getOrNull(SemanticsProperties.Selected) == true && words.withPlainSpaces() in texts
    }

/** The whole walk; each step fails with its own words. */
fun walkOnAHalfOpenPhone() {
    val backend = GhemotocBackend.forTesting(FixedSession(isSignedIn = true), SampleDatabase("forums", live = null))
    val app = openApp(Shot("book-walk", route = AppRoute.Forum("writing-help"), device = Device.Foldable), backend)

    // Step 1: bent with only a list open, the list keeps the whole window.
    app.bend(isHalfOpen = true)
    app.waitFor("the list") { app.shows(ONLY_IN_LIST) }
    assertFalse(app.shows(ONLY_IN_THREAD), "Nothing stands beside the list before a row is opened.")

    // Step 2: a row opens beside the list, is marked, and only the list has a Back arrow.
    app.tapOn(FIRST_THREAD)
    app.waitFor("the thread beside the list") { app.shows(ONLY_IN_LIST) && app.shows(ONLY_IN_THREAD) }
    assertTrue(app.isMarked(FIRST_THREAD), "The open row is marked.")
    assertEquals(1, app.countOf("Back"), "The page beside the list has no Back arrow.")
    app.savePicture("book-forum")

    // Step 3: another row takes its place.
    app.tapOn(SECOND_THREAD)
    app.waitFor("the other thread") { app.isMarked(SECOND_THREAD) && !app.isMarked(FIRST_THREAD) }

    // Step 4: the phone's Back closes the thread, not the forum.
    app.pressBack()
    assertTrue(app.shows(ONLY_IN_LIST) && !app.isMarked(SECOND_THREAD), "Back leaves the list in front.")

    // Step 5: laid flat, the thread stays in front, and Back leads to its list.
    app.tapOn(FIRST_THREAD)
    app.waitFor("the thread again") { app.isMarked(FIRST_THREAD) }
    app.bend(isHalfOpen = false)
    app.waitFor("the thread alone") { app.shows(ONLY_IN_THREAD) && !app.shows(ONLY_IN_LIST) }
    assertEquals(1, app.countOf("Back"), "Alone, the thread has its Back arrow.")

    // Step 6: bent again, it goes back beside the list.
    app.bend(isHalfOpen = true)
    app.waitFor("both sides again") { app.shows(ONLY_IN_LIST) && app.isMarked(FIRST_THREAD) }

    // Step 7: a window opens on the right of the fold.
    app.tapOn(ONLY_IN_LIST)
    app.savePicture("book-new-thread")
    app.close()
}
