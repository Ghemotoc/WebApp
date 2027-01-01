/*
 * Writes a recipe and a how-to the way a finger does (S1-E16-44): rows, a photo, what it contains,
 * and Publish pressed too early.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over LayoutAccount, and the fingers of EditorWalk.
 */
package tech.ghemotoc.android.pictures

import java.io.File
import kotlin.test.assertTrue
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.FileUploads
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.WebsiteAnswer
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination

/** A line on which every photo arrives. */
private object GoodLine : FileUploads {
    override suspend fun send(bucket: String, path: String, bytes: ByteArray): DataResult<Unit> = DataResult.Success(Unit)
}

/** The whole walk; each part starts with a new chapter. */
fun walkThroughRecipesAndHowTos() {
    aRecipeIsWritten()
    aTextBecomesARecipe()
    aHowToIsWritten()
    theOpenRowStandsBesideThePage()
    inEveryLook("recipe-editor") { LayoutAccount(WHOLE_RECIPE, "recipe", "Rye bread from the sixth floor") }
    inEveryLook("how-to-editor") { LayoutAccount(WHOLE_HOW_TO, "how_to", "A shelf over the door") }
}

private fun openLayout(shot: Shot, account: LayoutAccount): OpenApp {
    val backend = GhemotocBackend.forTesting(
        FixedSession(isSignedIn = true),
        account,
        files = SamplePhotos,
        tables = account,
        website = { _, _ -> DataResult.Success(WebsiteAnswer(isSuccess = true, body = "{}")) },
        uploads = GoodLine,
    )
    return openApp(shot.copy(tab = TopLevelDestination.Write, route = AppRoute.ChapterEditor("c4")), backend)
}

private fun aRecipeIsWritten() {
    val account = LayoutAccount("null", "recipe", "")
    val app = openLayout(Shot("recipe-editor-new"), account)
    app.lookFor("the page") { app.shows("Add ingredient") }
    app.savePicture("recipe-editor-new")

    // Step 1: Publish says what is missing; a tap on the first line goes to its field.
    app.press("Publish")
    app.lookFor("the card") { app.shows("Before publishing, fill in:") }
    app.savePicture("recipe-editor-missing")
    app.type("Rye bread", "Dish name")
    app.type("8", "Serves")
    app.type("20", "Prep")

    // Step 2: an ingredient with an amount that is no number, then a good one and another.
    app.scrollTo("Add ingredient")
    app.tapOn("Add ingredient")
    app.lookFor("the window") { app.shows("Amount") }
    app.savePicture("recipe-editor-amount")
    app.type("some", "Amount")
    app.type("rye flour", "Ingredient")
    app.tapOn("Done")
    app.lookFor("the reason") { app.showsPart("Write a number") }
    app.savePicture("recipe-editor-amount-wrong")
    app.type("150", "Amount")
    app.tapOn("Add another")
    app.waitFor("the ingredient in the account") { "\"item\":\"rye flour\"" in account.fields }
    app.type("salt", "Ingredient")
    app.tapOn("Done")
    app.waitFor("the second one") { "salt" in account.fields }

    // Step 3: a step with a photo.
    app.lookFor("the page") { app.shows("Add step") }
    app.scrollTo("Add step")
    app.tapOn("Add step")
    app.lookFor("the step") { app.shows("Timer (optional)") }
    app.type("Knead until the dough is smooth.", "Step 1")
    app.type("10", "Timer (optional)")
    app.tapOn("Add picture")
    app.answerWithFile(File("src/test/pictures/photos/step.jpg"))
    app.lookFor("the words") { app.shows("Alt text") }
    app.type("Smooth dough.", "Alt text")
    app.tapOn("Add")
    app.lookFor("the step again") { app.shows("Smooth dough.") }
    app.waitForPhotos()
    app.savePicture("recipe-editor-step")
    app.tapOn("Done")
    app.waitFor("the step in the account") { "Smooth dough." in account.fields && "\"timer_minutes\":10" in account.fields }

    // Step 4: what is in it.
    app.lookFor("the page") { app.shows("Contains") }
    app.scrollTo("Contains")
    app.tapOn("Contains")
    app.lookFor("the ticks") { app.shows("Allergens and diet") }
    app.tapOn("Gluten")
    app.savePicture("recipe-editor-contains")
    app.tapOn("Done")
    app.waitFor("the tick") { "\"allergens\":[\"gluten\"]" in account.fields }
    assertTrue("Before publishing, fill in:" !in app.nodes.toString())
    app.close()
}

/** The layout of a chapter with a text changes; its paragraphs are the steps. */
private fun aTextBecomesARecipe() {
    val account = LayoutAccount("null", "prose", "Rye bread", "Mix everything.\n\nKnead it well.\n\nBake it dark.")
    val app = openLayout(Shot("recipe-editor-from-text"), account)
    app.waitFor("the chapter") { app.shows("Chapter text") }
    app.tapOn("More options")
    app.tapOn("Layout")
    app.lookFor("the layouts") { app.showsPart("Recipe") }
    app.savePicture("recipe-editor-layouts")
    app.tapOn("Recipe")
    app.lookFor("the page") { app.shows("Add ingredient") }
    app.waitFor("the steps") { "Bake it dark." in account.fields }
    app.scrollTo("Add step")
    app.savePicture("recipe-editor-from-text")
    app.close()
}

private fun aHowToIsWritten() {
    val account = LayoutAccount(WHOLE_HOW_TO, "how_to", "A shelf over the door")
    val app = openLayout(Shot("how-to-editor-rows"), account)
    app.lookFor("the page") { app.shows("Add material") }

    // Step 1: without its safety notes, risky work can't be published.
    app.scrollTo("Safety notes")
    app.type("", "Safety notes")
    app.press("Publish")
    app.lookFor("the card") { app.shows("Before publishing, fill in:") }
    app.savePicture("how-to-editor-missing")

    // Step 2: a step has a line to check instead of a timer.
    app.scrollTo("Add step")
    app.tapOn("1. Mark the height of both brackets.")
    app.lookFor("the step") { app.shows("Check (optional)") }
    app.savePicture("how-to-editor-step")
    app.tapOn("Close")

    // Step 3: the menu of a row moves it down.
    app.lookFor("the page") { app.shows("Add material") }
    app.scrollTo("Add material")
    app.tapOn("Options for 2 brackets")
    app.lookFor("the menu") { app.shows("Move down") }
    app.tapOn("Move down")
    app.waitFor("the new order") { account.fields.indexOf("screws") in 0..<account.fields.indexOf("brackets") }
    app.close()
}

/** On a wide window a row opens beside the page, which stays in sight. */
private fun theOpenRowStandsBesideThePage() = listOf(Device.Tablet, Device.TabletNight).forEach { device ->
    val name = if (device == Device.Tablet) "recipe-editor-panel" else "recipe-editor-panel-night"
    val account = LayoutAccount(WHOLE_RECIPE, "recipe", "Rye bread from the sixth floor")
    val app = openLayout(Shot(name, device = device), account)
    app.lookFor("the page") { app.shows("Add ingredient") }
    app.scrollTo("For the starter")
    app.tapOn("150 g rye flour, sifted")
    app.lookFor("the panel") { app.shows("Amount") }
    app.waitForPhotos()
    app.savePicture(name)
    app.close()
}

/** The page of the account on each screen: its top, and the rows further down. */
private fun inEveryLook(name: String, account: () -> LayoutAccount) = listOf(
    Shot(name),
    Shot("$name-night", device = Device.PhoneNight),
    Shot("$name-tablet", device = Device.Tablet),
    Shot("$name-foldable", device = Device.Foldable),
    Shot("$name-ro-small", device = Device.SmallPhone, language = "ro"),
    Shot("$name-de-large", language = "de", textSize = 2f),
).forEach { shot ->
    val app = openLayout(shot, account())
    app.lookFor("the page") { app.showsPart("sifted") || app.showsPart("pine") || app.showsPart("brackets") }
    app.waitForPhotos()
    app.savePicture(shot.name)
    app.scrollTo(if (name.startsWith("recipe")) "500 g strong white flour" else "8 screws")
    app.savePicture("${shot.name}-rows")
    app.scrollToFoot()
    app.savePicture("${shot.name}-foot")
    app.close()
}
