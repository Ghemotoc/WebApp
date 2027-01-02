/*
 * Gives the story world sections of the writer's own, and looks up where a character appears, the way
 * a finger and a keyboard do (S1-E16-114), with pictures.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over PlanKeeper; the fingers of EditorWalk.kt.
 */
package tech.ghemotoc.android.pictures

import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlinx.coroutines.runBlocking
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.atlas.AtlasPage
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val LARGEST = 2f

private fun open(account: PlanKeeper, page: AtlasPage, itemId: String? = null, look: (Shot) -> Shot = { it }): OpenApp = openApp(
    look(Shot("shape-${page.pageName}", TopLevelDestination.Write, AppRoute.Atlas("sample-5", page, itemId), device = Device.TallPhone)),
    GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account, tables = account),
)

/** Everything that gives a plan its own shape, in one go. */
fun walkThroughShapingThePlan() {
    manageTheSections()
    renameSections()
    moveAnEntryToAnotherSection()
    openWhereACharacterAppears()
    lookAtTheShapeOtherwise()
}

private fun OpenApp.openSections() {
    tapOn("More for Story world")
    tapOn("Manage sections")
    lookFor("the sections") { showsPart("Keys") && showsPart("1 entry") }
}

private fun names(account: PlanKeeper) = runBlocking { account.sections() }.map { it.word("name") }

/** Adds a section, moves it up and deletes it; only an empty one offers Delete. */
private fun manageTheSections() {
    val account = PlanKeeper()
    val app = open(account, AtlasPage.World)
    app.openSections()
    app.savePicture("window-sections")
    app.tapOn("More for Keys")
    assertFalse(app.shows("Delete"), "A section with entries can't be deleted.")
    app.tapOn("Rename")
    app.tapOn("Close")
    app.tapOn("Add section")
    app.tapOn("Add section")
    app.lookFor("what is missing") { app.showsPart("Give the section a name.") }
    app.type("Rituals", "New section’s name")

    // Without a connection the name stays in the field.
    account.refuses = true
    app.tapOn("Add section")
    app.lookFor("why it didn't save") { app.showsPart("The section wasn’t added.") }
    app.savePicture("window-section-new")
    account.refuses = false
    app.tapOn("Add section")
    app.lookFor("the new section") { names(account).last() == "Rituals" && app.showsPart("0 entries") }
    app.tapOn("More for Rituals")
    app.tapOn("Up")
    app.lookFor("its new place") { names(account).takeLast(2) == listOf("Rituals", "Keys") }
    app.savePicture("window-sections-moved")
    app.tapOn("More for Rituals")
    app.tapOn("Delete")
    app.lookFor("the question") { app.showsPart("No undo.") }
    app.savePicture("window-section-delete")
    app.tapOn("Yes, delete")
    app.lookFor("the list without it") { "Rituals" !in names(account) && !app.showsPart("Rituals") }
    app.close()
}

/** A section of the writer's own needs a name; a ready-made one may lose its new name again. */
private fun renameSections() {
    val account = PlanKeeper()
    val app = open(account, AtlasPage.World)
    app.openSections()
    app.tapOn("More for Magic and rules")
    app.tapOn("Rename")
    app.type("What the walls can do", "Name of section 2")
    app.savePicture("window-section-rename")
    app.tapOn("Save")
    app.lookFor("the new name") { app.showsPart("What the walls can do") }
    app.tapOn("More for What the walls can do")
    app.tapOn("Rename")
    app.type("", "Name of section 2")
    app.tapOn("Save")
    app.lookFor("its own name") { app.showsPart("Magic and rules") }
    assertEquals("", names(account)[1])
    app.close()
}

/** The entry's window holds the section too, so a section can be emptied. */
private fun moveAnEntryToAnotherSection() {
    val app = open(PlanKeeper(), AtlasPage.Entry, "e4")
    app.tapOn("More for The key with no door")
    app.tapOn("Edit")
    app.lookFor("the section") { app.showsPart("Section") && app.showsPart("Keys") }
    app.savePicture("window-entry-section")
    app.close()
}

/** The chapters and the links on a character's page; a tap opens the place. */
private fun openWhereACharacterAppears() {
    val app = open(PlanKeeper(), AtlasPage.Character, "c1") { it.copy(isAtFoot = true) }
    app.lookFor("the chapters") { app.showsPart("Appears in") && app.showsPart("Point of view, present") }
    app.lookFor("the links") { app.showsPart("Mentioned in") && app.showsPart("Story world entry") }
    app.savePicture("character-places")
    app.tapOn("Fourth floor")
    app.lookFor("the entry") { app.showsPart("Nobody rents here.") }
    app.close()
}

/** The same at night, in the largest text and on a tablet. */
private fun lookAtTheShapeOtherwise() {
    val looks = mapOf<String, (Shot) -> Shot>(
        "night" to { it.copy(device = Device.TallPhoneNight) },
        "large" to { it.copy(textSize = LARGEST) },
        "tablet" to { it.copy(device = Device.UprightTablet) },
    )
    looks.forEach { (name, look) ->
        val world = open(PlanKeeper(), AtlasPage.World, look = look)
        world.openSections()
        world.savePicture("window-sections-$name")
        world.close()
        val character = open(PlanKeeper(), AtlasPage.Character, "c1", look)
        character.lookFor("the links") {
            // In the largest text and on a tablet they stand under the first screen.
            if (name != "night") character.scrollToFoot()
            character.showsPart("Mentioned in")
        }
        character.savePicture("character-places-$name")
        character.close()
    }
}
