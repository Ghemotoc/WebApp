/*
 * Fills in a character's sheet, adds details to it and writes marketing notes, the way a finger
 * and a keyboard do (S1-E16-41), with pictures.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over SheetAccount; the fingers of EditorWalk.kt.
 */
package tech.ghemotoc.android.pictures

import kotlin.test.assertEquals
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.atlas.AtlasPage
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val LARGEST = 2f

private val sheet = Shot("sheet", route = AppRoute.Atlas("lift", AtlasPage.Character, "c1"))
private val marketing = Shot("marketing", route = AppRoute.Atlas("lift", AtlasPage.Marketing))

private fun open(account: SheetAccount, shot: Shot): OpenApp =
    openApp(shot.copy(tab = TopLevelDestination.Write), GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account))

/** The sheet and the notes, in one go. */
fun walkThroughSheets() {
    fillInASheet()
    changeTheDetails()
    describeThePicture()
    writeMarketingNotes()
    pictureThemInOtherLooks()
}

/** Ready-made lines and the writer's own save together, and only what changed goes out. */
private fun fillInASheet() {
    val account = SheetAccount()
    val app = open(account, sheet)
    app.lookFor("the sheet") { app.showsPart("Locker number") && app.showsPart("Magic") }
    app.savePicture("sheet")
    app.tapOn("Edit: Basics")
    app.lookFor("the lines") { app.shows("Occupation") }
    app.savePicture("sheet-basics")
    app.type("Lift mechanic", "Occupation")
    app.type("215", "Locker number")
    app.tapOn("Save")
    app.lookFor("the new lines") { app.showsPart("Lift mechanic") && app.showsPart("215") }
    assertEquals(JsonPrimitive("34"), account.sheet["age_or_born"])
    app.close()
}

/** A detail in a new group, a group with another name, and a detail that goes and comes back. */
private fun changeTheDetails() {
    val account = SheetAccount()
    val app = open(account, sheet)
    app.openLine("Character fields")
    app.savePicture("sheet-details")
    app.tapOn("Add detail")
    app.tapOn("Add")
    app.lookFor("what is missing") { app.showsPart("Give the detail a name.") }
    app.type("Homeroom", "Detail name")
    app.tapOn("Section")
    app.tapOn("Add a group of details")
    app.lookFor("the group's field") { app.shows("Group name") }
    app.savePicture("sheet-new-detail")
    app.type("School", "Group name")
    app.tapOn("Add")
    app.lookFor("the new detail") { account.details.size == 3 && app.showsPart("Homeroom") }
    assertEquals(JsonPrimitive("School"), account.details.last()["own_group"])

    app.tapOn("Magic")
    app.type("Gifts", "Group name")
    app.tapOn("Save")
    app.lookFor("the group's new name") { app.showsPart("Gifts") }

    app.tapOn("Remove: Homeroom")
    app.lookFor("the way back") { app.shows("Bring back: Homeroom") }
    app.savePicture("sheet-details-removed")
    app.close()
}

/** The picture waits for a person, and its words change without it. */
private fun describeThePicture() {
    val account = SheetAccount()
    val app = open(account, sheet)
    app.openLine("Picture")
    app.lookFor("where the picture stands") { app.showsPart("A person on our team checks") }
    app.savePicture("sheet-picture")
    app.type("Ana holds a lamp.", "Describe the picture")
    app.tapOn("Save")
    app.lookFor("the save") { account.pictureWords == "Ana holds a lamp." }
    app.close()
}

private fun OpenApp.openLine(line: String) {
    lookFor("the sheet") { shows("More for Ana Dalca") }
    tapOn("More for Ana Dalca")
    tapOn(line)
    lookFor("the window") { shows("Close") }
}

/** A note, the blurb on the story page, and a note of the writer's own from its name to its end. */
private fun writeMarketingNotes() {
    val account = SheetAccount()
    val app = open(account, marketing)
    app.lookFor("the notes") { app.showsPart("A lift that listens") }
    app.savePicture("marketing")
    app.tapOn("Use on the story page")
    app.lookFor("the word that it is there") { app.showsPart("Blurb now on the story page.") }
    assertEquals("A lift that listens, and the woman who answers.", account.storyBlurb)
    app.tapOn("Edit: Back-cover blurb")
    app.lookFor("the count") { app.showsPart("47 of 500") }
    app.savePicture("marketing-blurb")
    app.type("A lift that listens.", "Back-cover blurb")
    app.tapOn("Save")
    app.lookFor("the old hint again") { app.showsPart("The story page keeps its blurb") }

    app.scrollToFoot()
    app.tapOn("Add detail")
    app.type("Newsletter", "Detail name")
    app.tapOn("Add")
    app.lookFor("the new note") { app.shows("Edit: Newsletter") }
    app.tapOn("Edit: Newsletter")
    app.type("In May.", "Text")
    app.savePicture("marketing-own-note")
    app.tapOn("Save")
    app.lookFor("its text") { app.showsPart("In May.") }
    app.tapOn("Edit: Newsletter")
    app.tapOn("Delete detail")
    app.lookFor("the question") { app.showsPart("Delete Newsletter and the text in it?") }
    app.tapOn("Delete detail")
    app.lookFor("the page without it") { account.ownNotes.isEmpty() && !app.shows("Edit: Newsletter") }
    app.close()
}

/** Both pages on a tablet, at night and with long words in large text. */
private fun pictureThemInOtherLooks() {
    listOf(sheet to "214", marketing to "A lift that listens").forEach { (page, landmark) ->
        val looks = listOf(
            page.copy(name = "${page.name}-tablet", device = Device.Tablet),
            page.copy(name = "${page.name}-night", device = Device.PhoneNight),
            page.copy(name = "${page.name}-de-large", language = "de", textSize = LARGEST),
        )
        looks.forEach { shot ->
            val app = open(SheetAccount(), shot)
            app.lookFor("the page") { app.showsPart(landmark) }
            app.measureParts()
            app.savePicture(shot.name)
            app.close()
        }
    }
}
