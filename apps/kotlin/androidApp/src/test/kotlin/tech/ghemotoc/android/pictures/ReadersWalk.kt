/*
 * Changes what readers see of a story's Atlas, the way a finger does (S1-E16-104, S1-E16-106), then looks at the
 * preview, at the pages that hold the same choices and at other screens.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over ReadersAccount; the fingers of EditorWalk.kt.
 */
package tech.ghemotoc.android.pictures

import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.TableReads
import tech.ghemotoc.ui.atlas.AtlasPage
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val LARGEST = 2f
private const val STORY = "sample-5"
private const val MIRA = "c1"
private const val BLOCK = "e1"
private const val SECTION = "s1"

/** The writer of the Atlas pictures; the choices are kept as the database keeps them. */
private class ReadersAccount(private val sample: SampleDatabase = SampleDatabase("atlas-pages", live = null)) :
    DatabaseCalls,
    TableReads by sample {
    /** What was changed, by the name of what it changes. */
    val changed = mutableMapOf<String, JsonElement>()

    /** Who is kept private now, by the item's ID. */
    val keptPrivate = mutableMapOf<String, JsonElement>()

    /** True while the database can't take a change. */
    @Volatile var refuses = false

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> = when (name) {
        "set_story_public_areas" -> keep("areas", args?.get("areas"), result)
        "set_plan_item_privacy" -> keep("is_private", args?.get("keep_private"), result).also {
            if (!refuses) keptPrivate[checkNotNull(args?.get("item_id")).jsonPrimitive.content] = checkNotNull(args["keep_private"])
        }
        "set_plan_item_show_from" -> keep("show_from", args?.get("chapter_code"), result)
        "set_character_public_parts" -> keep("parts", args?.get("parts"), result)
        "story_plan_visibility" -> when (val said = sample.call(name, args, JsonElement.serializer())) {
            is DataResult.Failure -> said
            is DataResult.Success -> DataResult.Success(DataJson.decodeFromJsonElement(result, withChanges(said.value.jsonObject)))
        }
        else -> sample.call(name, args, result)
    }

    private fun <R> keep(what: String, value: JsonElement?, result: KSerializer<R>): DataResult<R> {
        if (refuses) return DataResult.Failure(DataProblem.Offline)
        changed[what] = checkNotNull(value)
        return DataResult.Success(DataJson.decodeFromString(result, """{"outcome":"ok"}"""))
    }

    /** The recorded answer with Mira's choices and the areas as they are now. */
    private fun withChanges(recorded: JsonObject): JsonObject {
        val code = changed["show_from"]?.jsonPrimitive?.content.orEmpty()
        val mira = mapOf("is_private" to (keptPrivate[MIRA] ?: JsonPrimitive(false))) +
            if (code.isEmpty()) emptyMap() else mapOf("show_from" to JsonPrimitive(code))
        val items = recorded.getValue("items").jsonObject +
            keptPrivate.mapValues { (_, isPrivate) -> JsonObject(mapOf("is_private" to isPrivate)) } + (MIRA to JsonObject(mira))
        val parts = recorded.getValue("sheet_parts").jsonObject + changed["parts"]?.let { mapOf(MIRA to it) }.orEmpty()
        return JsonObject(
            recorded + mapOf(
                "areas" to (changed["areas"] ?: recorded.getValue("areas")),
                "items" to JsonObject(items),
                "sheet_parts" to JsonObject(parts),
            ),
        )
    }
}

private fun open(account: ReadersAccount, shot: Shot): OpenApp =
    openApp(shot.copy(tab = TopLevelDestination.Write), GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account, tables = account))

private fun page(name: String, page: AtlasPage, itemId: String? = null) = Shot(name, route = AppRoute.Atlas(STORY, page, itemId), device = Device.TallPhone)

private fun words(vararg parts: String) = JsonArray(parts.map(::JsonPrimitive))

/** Everything "What readers see" does, in one go. */
fun walkThroughWhatReadersSee() {
    chooseForMira()
    lookAtThePreview()
    keepOneRelationshipPrivate()
    keepOneSectionPrivate()
    val readers = page("readers", AtlasPage.Readers)
    listOf(
        readers.copy(name = "readers-night", device = Device.PhoneNight),
        readers.copy(name = "readers-large", textSize = LARGEST),
        readers.copy(name = "readers-de", language = "de"),
        readers.copy(name = "readers-tablet", device = Device.Tablet),
        page("readers-on-entry", AtlasPage.Entry, BLOCK).copy(isAtFoot = true),
        page("readers-on-character", AtlasPage.Character, MIRA).copy(isAtFoot = true),
        page("readers-on-character-large", AtlasPage.Character, MIRA).copy(isAtFoot = true, textSize = LARGEST),
        page("readers-on-world-large", AtlasPage.World).copy(textSize = LARGEST),
    ).forEach { shot ->
        val app = open(ReadersAccount(), shot)
        app.lookFor("the page ${shot.name}") {
            // The page grows once the answers are in, so its foot is looked for again.
            if (shot.isAtFoot) app.scrollToFoot()
            app.showsPart(if (shot.language == "de") "Mira" else "see")
        }
        app.savePicture(shot.name)
        app.close()
    }
}

/** The areas, then one character: the chapter, the parts of the sheet and "Keep private". */
private fun chooseForMira() {
    val account = ReadersAccount()
    val app = open(account, page("readers-walk", AtlasPage.Home))
    app.tapOn("What readers see")
    app.lookFor("the character who waits") { app.showsPart("From chapter 4: Forty lamps · no part of the sheet") }
    app.lookFor("the character kept back") { app.showsPart("Kept private") }
    app.savePicture("readers")
    app.tapOn("Timeline")
    app.lookFor("the new area") { account.changed["areas"] == words("characters", "bible", "timeline") }

    app.tapOn("Mira Dalca")
    app.lookFor("the choices") { app.showsPart("Readers see it from") }
    app.savePicture("window-readers-character")
    app.tapOn("Readers see it from")
    app.tapOn("Chapter 4: Forty lamps")
    app.lookFor("the chapter") { account.changed["show_from"] == JsonPrimitive("smp00504") }
    app.tapOn("Inside")
    app.lookFor("the new part") { account.changed["parts"] == words("basics", "look_and_voice", "inside") }

    // A change that doesn't save says so in the window, and the switch stays as it was.
    account.refuses = true
    app.tapOn("Keep private")
    app.lookFor("why it didn't save") { app.showsPart("That wasn’t saved. Try again.") }
    account.refuses = false
    app.tapOn("Keep private")
    app.lookFor("the chapter to go away") { !app.showsPart("Readers see it from") }
    assertEquals(JsonPrimitive(true), account.changed["is_private"])
    app.tapOn("Keep private")
    app.lookFor("the chapter again") { app.showsPart("Readers see it from") }
    app.tapOn("Done")
    app.lookFor("the line under the name") { app.showsPart("From chapter 4: Forty lamps · Basics, Look and voice, Inside") }
    app.close()
}

/** The writer sees what readers get, with the chapters, and nothing to report. */
private fun lookAtThePreview() {
    val app = open(ReadersAccount(), page("preview", AtlasPage.Readers))
    app.tapOn("Preview as a reader")
    app.lookFor("the waiting character") { app.showsPart("Shows from chapter 4: Forty lamps") }
    app.savePicture("preview")
    app.tapOn("Timeline")
    app.lookFor("an event") { app.showsPart("Autumn 1961") }
    assertFalse(app.showsPart("Report"), "A writer has nothing to report in the preview.")
    app.tapOn("Characters")
    app.tapOn("Anton Dalca")
    app.lookFor("the page of a waiting character") { app.showsPart("Shows from chapter 4: Forty lamps") }
    app.savePicture("preview-character")
    app.close()
}

/** The dots of a relationship on a character's page open its own choices, and the row says it is kept back (S1-E16-106). */
private fun keepOneRelationshipPrivate() {
    val account = ReadersAccount()
    val app = open(account, page("readers-relationship-page", AtlasPage.Character, MIRA).copy(isAtFoot = true))
    app.tapOn("More for Mira Dalca is the daughter of Anton Dalca")
    app.tapOn("What readers see")
    app.lookFor("the chapter it can wait for") { app.showsPart("Readers see it from") }
    app.savePicture("window-readers-relationship")
    account.refuses = true
    app.tapOn("Keep private")
    app.lookFor("why it didn't save") { app.showsPart("That wasn’t saved. Try again.") }
    account.refuses = false
    app.tapOn("Keep private")
    app.lookFor("the relationship to be kept back") { account.keptPrivate.values.singleOrNull() == JsonPrimitive(true) }
    app.tapOn("Done")
    app.lookFor("the row to say so") { app.showsPart("of Anton Dalca · Kept private") }
    app.savePicture("readers-relationship-kept")
    app.close()
}

/** A whole section of the story world is kept back; it never waits for a chapter (S1-E16-106). */
private fun keepOneSectionPrivate() {
    val account = ReadersAccount()
    val app = open(account, page("readers-section-page", AtlasPage.World))
    app.tapOn("What readers see of World and places")
    app.lookFor("the window") { app.showsPart("Keep private") }
    assertFalse(app.showsPart("Readers see it from"), "A section can't wait for a chapter, on the website either.")
    app.savePicture("window-readers-section")
    app.tapOn("Keep private")
    app.lookFor("the section to be kept back") { account.keptPrivate == mapOf<String, JsonElement>(SECTION to JsonPrimitive(true)) }
    app.tapOn("Done")
    app.lookFor("the heading to say so") { app.showsPart("Kept private") }
    app.savePicture("readers-section-kept")
    app.close()
}
