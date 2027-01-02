/*
 * Writing prompts and Character names with fingers (S1-E16-83): the card, the questions, a row that
 * unfolds, a language, a letter, a search and the window that makes a character; then other screens.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over answers of the public website, kept in names-and-prompts.json.
 */
package tech.ghemotoc.android.pictures

import java.io.File
import java.util.concurrent.CopyOnWriteArrayList
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.jsonObject
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.NamesKind
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.prompts.WritingKind

private const val ANSWERS = "src/test/pictures/answers/names-and-prompts.json"

/** A member's recorded answers, with the library and the names on top; it keeps what was asked. */
private class LibraryAccount(private val others: SampleDatabase = SampleDatabase("teacher", live = null)) : DatabaseCalls by others {
    private val answers = DataJson.parseToJsonElement(File(ANSWERS).readText()).jsonObject
    val asked = CopyOnWriteArrayList<Pair<String, JsonObject>>()

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        val sent = args ?: JsonObject(emptyMap())
        val language = (sent["name_language"] as? JsonPrimitive)?.content
        val answer = answers["$name $language"] ?: answers[name] ?: return others.call(name, args, result)
        asked += name to sent
        return DataResult.Success(DataJson.decodeFromJsonElement(result, answer))
    }

    /** The last words sent to [name] as [part]. */
    fun lastSent(name: String, part: String): String? = (asked.lastOrNull { it.first == name }?.second?.get(part) as? JsonPrimitive)?.content

    /** The app over these answers. */
    fun open(shot: Shot): OpenApp =
        openApp(shot, GhemotocBackend.forTesting(FixedSession(isSignedIn = true), this, files = SamplePhotos, tables = others))
}

/** Both pages, one after the other. */
internal fun walkThroughNamesAndPrompts() {
    walkThroughPrompts()
    walkThroughNames()
    namesAndPromptsOnOtherScreens()
}

private fun walkThroughPrompts() {
    val account = LibraryAccount()
    val app = account.open(Shot("prompts-walk", route = AppRoute.Prompts))
    app.lookFor("the card") { app.shows("The robot’s bedtime question") }
    app.savePicture("prompts")

    // Step 1: another prompt by chance takes the card's place.
    app.press("Surprise me")
    app.lookFor("the new prompt") { app.shows("The adopted tree") }

    // Step 2: two questions, and the answer stands on the card with "Start again".
    app.press("Help me pick")
    app.savePicture("prompts-question")
    app.press("A poem")
    app.press("Any kind")
    app.lookFor("the way to start again") { app.shows("Start again") }
    assertEquals("poem", account.lastSent("random_library_prompt", "wanted_kind"))
    app.close()

    // Step 3: a row opens and closes alone.
    val list = account.open(Shot("prompts-list", route = AppRoute.PromptList(WritingKind.Poem, "nature")))
    list.lookFor("the list") { list.shows("Wind with no manners") }
    assertFalse(list.shows("Start a poem"), "A closed row shows its name only")
    list.press("Wind with no manners")
    list.press("The first snow")
    list.savePicture("prompts-list-open")
    assertEquals(2, list.controls.count { it.saysAnywhere("Start a poem") }, "Opening a row closes no other")
    list.close()
}

private fun walkThroughNames() {
    val account = LibraryAccount()
    val app = account.open(Shot("names-walk", route = AppRoute.CharacterNames()))
    app.lookFor("the card") { app.shows("Anya") }
    app.savePicture("names")

    // Step 1: three questions.
    app.press("Help me pick")
    app.press("A first name")
    app.savePicture("names-question-language")
    app.press("Any language")
    app.savePicture("names-question-letter")
    app.press("First names that start with T")
    app.lookFor("the way to start again") { app.shows("Start again") }
    assertEquals("t", account.lastSent("random_character_names", "name_letter"))

    // Step 2: the name becomes a character in a story.
    app.press("Use this name: Lúcia")
    app.lookFor("the stories") { app.shows("Which story?") }
    app.savePicture("names-use")
    app.press("Create character")
    app.waitFor("the new character") { account.asked.any { it.first == "create_story_character" } }
    app.close()

    // Step 3: a language has its letters, and a letter its names.
    val swedish = account.open(Shot("names-swedish", route = AppRoute.CharacterNames(NamesKind.First, "swedish")))
    swedish.lookFor("the language") { swedish.shows("Swedish first names") }
    swedish.scrollToFoot()
    swedish.savePicture("names-swedish-letters")
    swedish.press("First names that start with T")
    swedish.lookFor("the names") { swedish.shows("Tage") }
    swedish.savePicture("names-letter")
    swedish.close()

    // Step 4: nothing is asked before Search.
    val search = account.open(Shot("names-search", route = AppRoute.NameSearch(NamesKind.First)))
    search.typeWords("star")
    assertTrue(account.asked.none { it.first == "search_character_names" }, "Typing asked the database")
    search.tapOn("Search")
    search.lookFor("the names") { search.shows("Names that mean star") }
    search.savePicture("names-search")
    search.close()
}

/** Night, tablets and the largest text. */
private fun namesAndPromptsOnOtherScreens() {
    val names = AppRoute.CharacterNames(NamesKind.First, "swedish")
    listOf("prompts" to AppRoute.Prompts, "names-swedish" to names, "prompt-one" to AppRoute.LibraryPrompt(2)).forEach { (name, route) ->
        listOf(
            Shot("$name-tablet", route = route, device = Device.Tablet),
            Shot("$name-night-de", route = route, device = Device.PhoneNight, language = "de"),
            Shot("$name-large", route = route, device = Device.SmallPhone, textSize = 2f),
        ).forEach { shot ->
            val app = LibraryAccount().open(shot)
            letItSettle()
            app.savePicture(shot.name)
            app.close()
        }
    }
}
