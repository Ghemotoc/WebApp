/*
 * A tablet's menu (S1-E16-53 and 57): three pairs and the shelves opened last, over a foot with the account,
 * Settings and Log out; open and closed, for a member and a visitor. It takes the pictures too.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over the sample answers.
 */
package tech.ghemotoc.android.pictures

import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsNode
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import kotlin.test.assertEquals
import kotlin.test.assertTrue
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val LARGEST = 2f
private const val CLOSE = "Close menu"
private const val SHELF_ROW = "For a rainy Sunday, 4 stories"

/** Where the page starts: the panel of 248 with 8 on both sides of it. */
private const val PAGE_START = 264

private fun open(shot: Shot, person: String = "teacher"): OpenApp {
    val database = SampleDatabase(person, live = null)
    return openApp(shot, GhemotocBackend.forTesting(FixedSession(isSignedIn = person != "visitor"), database, files = SamplePhotos, tables = database))
}

private fun SemanticsNode.left(): Int = (positionInRoot.x / layoutInfo.density.density + 0.5f).toInt()

/** What the controls left of the page say, from the top. */
private fun OpenApp.menuNames(): List<String> = controls
    .filter { it.left() < PAGE_START && SemanticsActions.OnClick in it.config }
    .sortedWith(compareBy({ it.positionInRoot.y }, { it.positionInRoot.x }))
    .map { node ->
        node.config.getOrNull(SemanticsProperties.ContentDescription)?.joinToString(" ")
            ?: node.config.getOrNull(SemanticsProperties.Text).orEmpty().joinToString(" ") { it.text }
    }

/** The names of the marked pages in the menu. */
private fun OpenApp.marked(): Int = nodes.count { it.left() < PAGE_START && it.config.getOrNull(SemanticsProperties.Selected) == true }

/** Everything about the menu, in one go. */
internal fun walkThroughTheTabletMenu() {
    aMembersMenu()
    settingsMarksNoPage()
    theShelves()
    aVisitorsMenu()
    picturesOfTheMenu()
}

private fun aMembersMenu() {
    val app = open(Shot("tablet-menu", device = Device.Tablet))
    app.lookFor("the account") { app.menuNames().any { it.startsWith("Settings") } }
    val names = app.menuNames()
    assertEquals(listOf(CLOSE, "Home", "Search", "Library", "Write"), names.take(5))
    assertEquals("Together", names[6])
    assertEquals(listOf("Settings", "Log out"), names.takeLast(2))
    app.savePicture("menu-open")
    app.close()
}

private fun settingsMarksNoPage() {
    val app = open(Shot("tablet-menu", TopLevelDestination.Library, device = Device.Tablet))
    assertEquals(1, app.marked())
    app.press("Settings")
    app.lookFor("Settings") { app.marked() == 0 }
    app.savePicture("menu-settings")
    app.close()
}

private fun theShelves() {
    val app = open(Shot("tablet-menu", device = Device.Tablet))
    app.lookFor("the shelf") { SHELF_ROW in app.menuNames() }
    app.press(SHELF_ROW)
    app.lookFor("the open shelf") { app.showsPart("The Counterfeit Orchard") && app.marked() == 1 }
    app.savePicture("menu-shelf")
    app.press("Shelves")
    app.lookFor("the folded group") { SHELF_ROW !in app.menuNames() }
    assertEquals(1, app.marked(), "With the group folded, Library is marked.")
    app.savePicture("menu-shelves-folded")
    app.pressBack()
    app.press("Shelves")
    app.lookFor("the Library") { SHELF_ROW in app.menuNames() && app.marked() == 1 }
    app.close()
}

private fun aVisitorsMenu() {
    val app = open(Shot("tablet-menu", device = Device.Tablet), "visitor")
    app.lookFor("the way in") { "Log in" in app.menuNames() }
    assertEquals(listOf(CLOSE, "Home", "Search", "Library", "Write", "Log in", "Settings"), app.menuNames())
    app.savePicture("menu-visitor")
    app.press("Settings")
    app.lookFor("a visitor's Settings") { app.marked() == 0 }
    app.savePicture("menu-visitor-settings")
    assertTrue("Log out" !in app.menuNames(), "A visitor has nothing to log out of.")
    app.close()
}

private fun picturesOfTheMenu() {
    listOf(
        Shot("menu-open-night", TopLevelDestination.Profile, device = Device.TabletNight),
        Shot("menu-open-largest", TopLevelDestination.Library, device = Device.Tablet, textSize = LARGEST, language = "de"),
        Shot("menu-closed", TopLevelDestination.Library, device = Device.Tablet),
        Shot("menu-closed-night", TopLevelDestination.Profile, device = Device.TabletNight),
        Shot("menu-upright", device = Device.UprightTablet),
        Shot("menu-large", device = Device.Tablet, textSize = 1.3f),
        Shot("menu-foldable-spanish", device = Device.Foldable, language = "es"),
        Shot("menu-foldable-largest", TopLevelDestination.Write, device = Device.Foldable, textSize = LARGEST, language = "de"),
    ).forEach { shot ->
        val app = open(shot)
        if ("closed" in shot.name) app.press(CLOSE)
        app.savePicture(shot.name)
        app.close()
    }
    val closed = open(Shot("menu-visitor-closed", TopLevelDestination.Profile, device = Device.Tablet), "visitor")
    closed.press(CLOSE)
    closed.savePicture("menu-visitor-closed")
    closed.close()
}
