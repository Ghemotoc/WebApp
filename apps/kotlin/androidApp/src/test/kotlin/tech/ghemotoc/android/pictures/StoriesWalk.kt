/*
 * Moves between stories beside the editor the way a finger and a keyboard do (S1-E16-33): nothing
 * typed is lost, the list closes and opens apart from the menu, and a narrow window keeps the page.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over TwoStoriesAccount; the fingers of EditorWalk.kt.
 */
package tech.ghemotoc.android.pictures

import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.int
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.TableReads
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val CLOSE_LIST = "Close story list"
private const val OPEN_LIST = "Open story list"
private const val CLOSE_MENU = "Close menu"
private const val OPEN_MENU = "Open menu"

/** An account with a chapter in each of two stories; "lift" is the one worked on last. */
private class TwoStoriesAccount : DatabaseCalls, TableReads {
    private class Kept(val story: String, val title: String, val editedAt: String, @Volatile var body: String, @Volatile var version: Int = 1)

    private val chapters = mapOf(
        "lift1" to Kept("lift", "Under the Lift", "2026-12-27T10:00:00Z", "The lift stopped."),
        "salt1" to Kept("salt", "The Salt Mine Choir", "2026-12-20T10:00:00Z", "Forty miners sing."),
    )

    /** True once the second story's chapter is gone. */
    @Volatile var isSaltDeleted = false

    fun bodyOf(code: String): String = chapters.getValue(code).body

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        if (name != "save_chapter_draft") return DataResult.Failure(DataProblem.ServerError)
        val sent = requireNotNull(args)
        val code = sent.values.firstNotNullOf { value -> chapters.keys.firstOrNull { value.toString() == "\"$it\"" } }
        val chapter = chapters.getValue(code)
        val isNewest = sent.getValue("expected_version").jsonPrimitive.int == chapter.version
        if (isNewest) {
            chapter.body = sent.getValue("body").jsonPrimitive.content
            chapter.version += 1
        }
        val answer = """{"status":"${if (isNewest) "saved" else "conflict"}","version":${chapter.version}}"""
        return DataResult.Success(DataJson.decodeFromString(result, answer))
    }

    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> =
        when (table) {
            "stories" -> decoded(row, storyRows())
            // Without a username writing would be off.
            "profiles" -> decoded(row, """[{"handle":"ana"}]""")
            else -> DataResult.Success(emptyList())
        }

    override suspend fun <R> rowsWhere(
        table: String,
        columns: String,
        column: String,
        value: String,
        row: KSerializer<R>,
    ): DataResult<List<R>> = when {
        value in chapters -> decoded(row, "[${editorRow(value)}]")
        else -> DataResult.Success(emptyList())
    }

    private fun <R> decoded(row: KSerializer<R>, json: String) = DataResult.Success(DataJson.decodeFromString(ListSerializer(row), json))

    private fun storyRows(): String = chapters.entries.filterNot { isSaltDeleted && it.key == "salt1" }.joinToString(",", "[", "]") { (code, kept) ->
        """{"slug":"${kept.story}","title":"${kept.title}","created_at":"2026-12-01T10:00:00Z","categories":{"slug":"fiction"},
            "chapters":[{"code":"$code","position":1,"status":"draft","draft_saved_at":"${kept.editedAt}"}]}"""
    }

    private fun editorRow(code: String): String {
        val kept = chapters.getValue(code)
        val body = DataJson.encodeToString(kotlinx.serialization.serializer<String>(), kept.body)
        return """{"code":"$code","status":"draft","position":1,"draft_title":"","draft_version":${kept.version},"draft_body":$body,
            "draft_saved_at":"${kept.editedAt}","stories":{"slug":"${kept.story}","title":"${kept.title}","chapters":[{"position":1}]}}"""
    }
}

/** Whether a text field holds [words]. The screen is measured first: a pane that just came has no parts before that. */
internal fun OpenApp.holdsText(words: String): Boolean {
    measureParts()
    return nodes.any { words in it.config.getOrNull(SemanticsProperties.EditableText)?.text.orEmpty() }
}

private fun openWrite(account: TwoStoriesAccount, route: AppRoute? = null): OpenApp {
    val backend = GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account, tables = account)
    return openApp(Shot("stories-walk", TopLevelDestination.Write, route, Device.Tablet), backend)
}

/** The whole walk; each step fails with its own words. */
fun walkBetweenStories() {
    val account = TwoStoriesAccount()
    val app = openWrite(account)

    // Step 1: from 1000 wide the stories stand beside the chapter worked on last, with nothing to go back to.
    app.waitFor("the newest draft") { app.holdsText("The lift stopped.") }
    assertTrue(app.showsPart("The Salt Mine Choir") && app.shows(CLOSE_LIST), "The stories stand beside the editor.")
    assertFalse(app.shows("Back"), "The tab's own page has no Back.")

    // Step 2: another story at once after typing, before the half second in which the text saves by itself.
    app.type("The lift stopped. Again")
    app.tapOn("The Salt Mine Choir")
    app.waitFor("the other story") { app.holdsText("Forty miners sing.") }
    app.waitFor("the words typed last") { account.bodyOf("lift1") == "The lift stopped. Again" }
    app.tapOn("Under the Lift")
    app.waitFor("the words again") { app.holdsText("The lift stopped. Again") }
    assertEquals("Forty miners sing.", account.bodyOf("salt1"))

    // Step 3: the list and the menu close one by one.
    app.tapOn(CLOSE_LIST)
    assertTrue(app.shows(OPEN_LIST) && !app.showsPart("The Salt Mine Choir"), "The list is closed.")
    assertTrue(app.shows(CLOSE_MENU), "The menu is still open.")
    app.tapOn(CLOSE_MENU)
    app.tapOn(OPEN_LIST)
    assertTrue(app.shows(CLOSE_LIST) && app.shows(OPEN_MENU), "The list is open and the menu still closed.")

    // Step 4: too narrow for both, the text stays in front, and Back shows the stories.
    app.tapOn(CLOSE_LIST)
    app.measureWindowAs(widthInDp = 800)
    app.waitFor("the editor alone") { app.shows("Back") && app.holdsText("The lift stopped. Again") }
    assertFalse(app.shows(OPEN_LIST), "One page at a time has no list to open.")
    app.tapOn("Back")
    app.waitFor("the stories") { app.showsPart("Continue Under the Lift") && !app.shows("Back") }

    // Step 5: the app remembers that the list was closed.
    app.measureWindowAs(widthInDp = null)
    app.waitFor("the list still closed") { app.shows(OPEN_LIST) && !app.shows(CLOSE_LIST) }
    app.close()
    leaveADeletedChapter()
}

/** A chapter deleted on another device gives its place to the next one. */
private fun leaveADeletedChapter() {
    val account = TwoStoriesAccount()
    val app = openWrite(account, AppRoute.ChapterEditor("salt1"))
    app.waitFor("the chapter with the list") { app.holdsText("Forty miners sing.") && app.showsPart("Under the Lift") }
    assertTrue(app.shows("Back"), "A page opened on top has Back.")
    account.isSaltDeleted = true
    app.pauseAndReturn()
    app.waitFor("the other story") { app.holdsText("The lift stopped.") }
    assertFalse(app.showsPart("The Salt Mine Choir"))
    app.close()
}
