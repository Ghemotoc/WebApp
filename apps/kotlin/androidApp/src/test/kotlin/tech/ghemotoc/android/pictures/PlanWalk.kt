/*
 * Fills in the plan of a chapter from the editor and from the Story Atlas, the way a finger and a
 * keyboard do (S1-E16-41), with pictures.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over PlanAccount; the fingers of EditorWalk.kt.
 */
package tech.ghemotoc.android.pictures

import kotlin.test.assertEquals
import kotlin.test.assertFalse
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.atlas.AtlasPage
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val LARGEST = 2f

private fun open(account: PlanAccount, shot: Shot): OpenApp =
    openApp(shot.copy(tab = TopLevelDestination.Write), GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account, tables = account))

/** Everything a plan can do, in one go. */
fun walkThroughThePlan() {
    fillInThePlan()
    arrangeTheScenes()
    openItFromTheStoryline()
    openItFromARecipe()
    pictureThePlanInOtherLooks()
}

private fun OpenApp.openPlan() {
    lookFor("the chapter") { shows("Chapter text") }
    tapOn("More options")
    tapOn("Plan")
    lookFor("the plan") { showsPart("Plan for chapter 4") && showsPart("The night porter") }
}

/** Words save by themselves, a wrong number says what to type, and a tick saves at once. */
private fun fillInThePlan() {
    val account = PlanAccount()
    val app = open(account, Shot("plan", route = AppRoute.ChapterEditor("c4")))
    app.openPlan()
    app.savePicture("chapter-plan")
    app.type("The voice on the radio is hers.", "What happens")
    app.lookFor("the save") { account.plan.getValue("summary").toString() == "\"The voice on the radio is hers.\"" }
    app.leaveTheField()

    app.tapOn("Word target")
    app.type("lots", "Word target")
    app.tapOn("Save")
    app.lookFor("what to type") { app.showsPart("Use a whole number") }
    app.savePicture("chapter-plan-number")
    app.type("2 500", "Word target")
    app.tapOn("Save")
    app.lookFor("the new target") { app.showsPart("2,500") }

    app.tapOn("Add a character")
    app.savePicture("chapter-plan-characters")
    app.tapOn("Mr. Weiss")
    app.lookFor("who is there") { "c3" in account.present }

    account.isOffline = true
    app.tapOn("The night porter")
    app.lookFor("why it didn't save") { app.showsPart("That wasn’t saved.") }
    assertEquals(setOf("c1", "c2", "c3"), account.present)
    app.savePicture("chapter-plan-offline")
    app.close()
}

/** Adds a scene, moves it up and deletes it. */
private fun arrangeTheScenes() {
    val account = PlanAccount()
    val app = open(account, Shot("plan-scenes", route = AppRoute.ChapterEditor("c4")))
    app.openPlan()
    app.tapOn("More details")
    app.lookFor("the scenes") { app.showsPart("Between floors") }
    app.savePicture("chapter-plan-details")
    app.tapOn("Add scene")
    app.tapOn("Add scene")
    app.lookFor("what is missing") { app.showsPart("A scene needs a title.") }
    app.savePicture("chapter-plan-scene")
    app.type("The roof", "Title of scene 3")
    app.tapOn("Add scene")
    app.lookFor("the new scene") { account.scenes.size == 3 && app.showsPart("The roof") }
    app.tapOn("More for The roof")
    app.tapOn("Earlier")
    app.lookFor("its new place") { account.scenes[1].toString().contains("The roof") }
    app.tapOn("More for The roof")
    app.tapOn("Delete")
    app.lookFor("the question") { app.shows("Yes, delete") }
    app.savePicture("chapter-plan-delete-scene")
    app.tapOn("Yes, delete")
    app.lookFor("the list without it") { account.scenes.size == 2 && !app.showsPart("The roof") }
    app.close()
}

/** In the Story Atlas a chapter opens its plan, and the plan leads to the text. */
private fun openItFromTheStoryline() {
    val app = open(PlanAccount(), Shot("plan-storyline", route = AppRoute.Atlas("lift", AtlasPage.Storyline)))
    app.lookFor("the chapters") { app.showsPart("The night porter") }
    app.tapOn("Draft")
    app.lookFor("the plan") { app.showsPart("Plan for chapter 1") }
    assertFalse(app.shows("Story Atlas"))
    app.tapOn("Open the editor")
    app.lookFor("the text") { app.shows("Chapter text") }
    app.close()
}

/** A recipe has no text to write in, and its plan opens from the same menu and saves the same way. */
private fun openItFromARecipe() {
    val account = PlanAccount()
    val recipe = LayoutAccount(WHOLE_RECIPE, "recipe", "Rye bread from the sixth floor")
    val backend = GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account, files = SamplePhotos, tables = recipe)
    val app = openApp(Shot("plan-recipe", tab = TopLevelDestination.Write, route = AppRoute.ChapterEditor("c4")), backend)
    app.lookFor("the recipe") { app.shows("Ingredients") }
    app.tapOn("More options")
    app.tapOn("Plan")
    app.lookFor("the plan") { app.showsPart("Plan for chapter") && app.showsPart("The night porter") }
    app.savePicture("chapter-plan-recipe")
    app.type("Everybody on the sixth floor bakes.", "What happens")
    app.lookFor("the save") { account.plan.getValue("summary").toString() == "\"Everybody on the sixth floor bakes.\"" }
    app.close()
}

/** The plan and its details on other devices, at night and with long words in large text. */
private fun pictureThePlanInOtherLooks() {
    val plan = Shot("chapter-plan", route = AppRoute.ChapterEditor("c4"))
    val looks = listOf(
        plan.copy(name = "chapter-plan-tablet", device = Device.Tablet),
        plan.copy(name = "chapter-plan-night", device = Device.PhoneNight),
        plan.copy(name = "chapter-plan-de-large", language = "de", textSize = LARGEST),
    )
    val words = mapOf("en" to Triple("More options", "Plan", "More details"), "de" to Triple("Weitere Optionen", "Plan", "Weitere Angaben"))
    looks.forEach { shot ->
        val (menu, line, details) = words.getValue(shot.language)
        val app = open(PlanAccount(), shot)
        app.lookFor("the menu") { app.shows(menu) }
        app.tapOn(menu)
        app.tapOn(line)
        app.lookFor("the plan") { app.showsPart("The night porter") }
        app.measureParts()
        app.savePicture(shot.name)
        app.tapOn(details)
        app.lookFor("the scenes") { app.showsPart("Between floors") }
        app.savePicture("${shot.name}-details")
        app.close()
    }
}
