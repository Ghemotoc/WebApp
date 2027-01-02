/*
 * Changes, deletes and brings back parts of a story's Atlas, the way a finger and a keyboard do
 * (S1-E16-113), with pictures.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over PlanKeeper; the fingers of EditorWalk.kt.
 */
package tech.ghemotoc.android.pictures

import kotlin.test.assertEquals
import kotlinx.coroutines.runBlocking
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.atlas.AtlasPage
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val LARGEST = 2f
private const val MENTORS = "More for Mira Dalca mentors The boy from the ninth floor"

private fun open(account: PlanKeeper, page: AtlasPage, itemId: String? = null, look: (Shot) -> Shot = { it }): OpenApp = openApp(
    look(Shot("plan-${page.pageName}", TopLevelDestination.Write, AppRoute.Atlas("sample-5", page, itemId), device = Device.TallPhone)),
    GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account, tables = account),
)

private fun openMira(account: PlanKeeper, look: (Shot) -> Shot = { it }) = open(account, AtlasPage.Character, "c1") { look(it.copy(isAtFoot = true)) }

/** Everything that changes a plan, in one go. */
fun walkThroughChangingThePlan() {
    changeARelationship()
    colorARelationship()
    bringBackARelationship()
    changeAnEvent()
    bringBackAnEvent()
    renameAndDeleteAnAct()
    changeAndBringBackANote()
    lookAtThePlanOtherwise()
}

/** Another kind, with words of the writer's own and a note; "Undo" gives the old one back. */
private fun changeARelationship() {
    val account = PlanKeeper()
    val app = openMira(account)
    app.lookFor("the category") { app.showsPart("Allies") }
    app.savePicture("plan-relationships")
    app.tapOn(MENTORS)
    app.tapOn("Change")
    app.lookFor("the kind it has") { app.showsPart("mentors") }
    app.type("Since the night the lift stopped.", "Note (optional)")
    app.savePicture("window-change-relationship")

    // Without a connection nothing typed is lost.
    account.refuses = true
    app.tapOn("Save")
    app.lookFor("why it didn't save") { app.showsPart("connection") || app.showsPart("offline") || app.showsPart("Try again") }
    account.refuses = false
    app.tapOn("Save")
    app.lookFor("the line with Undo") { app.showsPart("Relationship changed.") }
    app.savePicture("plan-relationship-changed")
    assertEquals("Since the night the lift stopped.", noteOf(account))
    app.tapOn("Undo")
    app.lookFor("the old one") { noteOf(account).isEmpty() }
    app.close()
}

private fun noteOf(account: PlanKeeper) = runBlocking { account.relationships() }.single { it.word("id") == "r3" }.word("note")

/** A color belongs to the category and saves at once. */
private fun colorARelationship() {
    val account = PlanKeeper()
    val app = openMira(account)
    app.tapOn(MENTORS)
    app.tapOn("Color for Allies")
    app.lookFor("the colors") { app.showsPart("Violet") }
    app.savePicture("window-relationship-color")
    app.tapOn("Green")
    app.lookFor("the new color") { account.colors == mapOf("allies" to JsonPrimitive("green")) }
    app.tapOn("Done")
    app.savePicture("plan-relationship-color")
    app.close()
}

/** Deleting doesn't ask, because "Undo" brings it back, and a second try works when the first had no connection. */
private fun bringBackARelationship() {
    val account = PlanKeeper()
    val app = openMira(account)
    val ids = { runBlocking { account.relationships() }.map { it.word("id") }.toSet() }
    app.tapOn(MENTORS)
    app.savePicture("menu-relationship")
    app.tapOn("Delete")
    app.lookFor("the line with Undo") { app.showsPart("Removed.") }
    assertEquals(setOf("r1", "r2"), ids())
    account.refuses = true
    app.tapOn("Undo")
    app.lookFor("the second chance") { app.showsPart("Couldn’t undo.") }
    account.refuses = false
    app.tapOn("Undo")
    app.lookFor("the relationship") { "r3" in ids() && app.showsPart("mentors The boy") }
    app.close()
}

/** The form holds what the event says; the date and its place in the order change. */
private fun changeAnEvent() {
    val account = PlanKeeper()
    val app = open(account, AtlasPage.Timeline)
    app.tapOn("The lift is built")
    app.lookFor("the event") { app.showsPart("Anton signs") }
    app.savePicture("window-event")
    app.tapOn("Edit")
    app.lookFor("its number") { app.showsPart("19611001") || app.shows("Save") }
    app.savePicture("window-change-event")
    app.type("Spring 1962", "Date as it shows")
    app.tapOn("Save")
    app.lookFor("the new date") { app.showsPart("Spring 1962") }
    val event = runBlocking { account.events() }.single { it.word("id") == "v1" }
    assertEquals(listOf("The lift is built", "Anton signs the inside of the shaft."), listOf(event.word("title"), event.word("description")))
    app.close()
}

private fun bringBackAnEvent() {
    val account = PlanKeeper()
    val app = open(account, AtlasPage.Timeline)
    app.tapOn("The lift is built")
    app.tapOn("Delete")
    app.lookFor("the line with Undo") { app.showsPart("Removed.") && runBlocking { account.events() }.size == 1 }
    app.savePicture("plan-event-removed")
    app.tapOn("Undo")
    app.lookFor("the event") { app.showsPart("The lift is built") }
    app.close()
}

/** An act asks first, because nothing brings it back; its chapters stay. */
private fun renameAndDeleteAnAct() {
    val app = open(PlanKeeper(), AtlasPage.Storyline)
    app.lookFor("the acts") { app.showsPart("Between floors") }
    app.savePicture("plan-acts")
    app.tapOn("Edit act: Act 2. Between floors")
    app.type("The fourth floor", "Act name")
    app.savePicture("window-edit-act")
    app.tapOn("Save")
    app.lookFor("the new name") { app.showsPart("The fourth floor") }
    app.tapOn("Edit act: Act 2. The fourth floor")
    app.tapOn("Delete act")
    app.lookFor("the question") { app.showsPart("2 chapters stay in the book") }
    app.savePicture("window-delete-act")
    app.tapOn("Delete act")
    app.lookFor("the chapters without an act") { !app.showsPart("The fourth floor") && app.showsPart("Forty lamps") }
    app.close()
}

/** A note gets an outcome, goes away and comes back. */
private fun changeAndBringBackANote() {
    val app = open(PlanKeeper(), AtlasPage.Notes)
    val more = "More for “The lift stops wherever somebody has lied.”"
    app.tapOn(more)
    app.tapOn("Edit")
    app.lookFor("the note") { app.shows("Save") }
    app.type("It opens chapter 3.", "Action or outcome")
    app.savePicture("window-note")
    app.tapOn("Save")
    app.lookFor("what came of it") { app.showsPart("It opens chapter 3.") }
    app.savePicture("plan-note-outcome")
    app.tapOn(more)
    app.tapOn("Delete")
    app.lookFor("the line with Undo") { app.showsPart("Removed.") && !app.showsPart("The lift stops") }
    app.tapOn("Undo")
    app.lookFor("the note") { app.showsPart("It opens chapter 3.") }
    app.close()
}

/** The same windows at night, in the largest text and on a tablet. */
private fun lookAtThePlanOtherwise() {
    val looks = mapOf<String, (Shot) -> Shot>(
        "night" to { it.copy(device = Device.PhoneNight) },
        "large" to { it.copy(textSize = LARGEST) },
        "tablet" to { it.copy(device = Device.Tablet) },
    )
    looks.forEach { (name, look) ->
        val app = openMira(PlanKeeper(), look)
        // The relationships stand under the first screen of a short phone.
        app.lookFor("the menu") {
            app.scrollToFoot()
            app.showsPart("Allies")
        }
        app.savePicture("plan-relationships-$name")
        app.tapOn(MENTORS)
        app.tapOn("Color for Allies")
        app.lookFor("the colors") { app.showsPart("Violet") }
        app.savePicture("window-relationship-color-$name")
        app.tapOn("Done")
        app.tapOn(MENTORS)
        app.tapOn("Change")
        app.lookFor("the window") { app.shows("Save") }
        app.savePicture("window-change-relationship-$name")
        app.close()
    }
    val storyline = open(PlanKeeper(), AtlasPage.Storyline, look = looks.getValue("large"))
    storyline.lookFor("the acts") { storyline.showsPart("Between floors") }
    storyline.savePicture("plan-acts-large")
    storyline.close()
}
