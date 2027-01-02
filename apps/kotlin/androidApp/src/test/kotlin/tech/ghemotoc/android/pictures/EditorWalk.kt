/*
 * Writes a chapter in the real editor, the way a finger and a keyboard do (S1-E16-13): typing, bold,
 * a change on another device, choosing a text, and a lost connection.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there); PublishingWalk uses
 * the same fingers.
 * What it calls next: openApp() over OneChapterAccount.
 */
package tech.ghemotoc.android.pictures

import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsNode
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.TextRange
import kotlin.test.assertEquals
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

private const val TEXT_FIELD = "Chapter text"
private const val ROMANIAN_TEXT_FIELD = "Textul capitolului"
private const val LONG_CHAPTER = 12

/** Saving waits half a second after the typing; this is long enough on a slow computer too. */
private const val LONGEST_WAIT_IN_MILLIS = 15_000L
private const val LOOK_AGAIN_IN_MILLIS = 50L

/** An account with one chapter that follows the version rule of save_chapter_draft(). */
internal class OneChapterAccount : DatabaseCalls, TableReads {
    @Volatile var body = "The lift stopped."

    @Volatile var version = 1

    @Volatile var isOffline = false

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        if (isOffline) return DataResult.Failure(DataProblem.Offline)
        if (name == "keep_unpicked_chapter_version") {
            return DataResult.Success(DataJson.decodeFromString(result, """{"status":"kept"}"""))
        }
        if (name != "save_chapter_draft") return DataResult.Failure(DataProblem.ServerError)
        val sent = requireNotNull(args)
        val isNewest = sent.getValue("expected_version").jsonPrimitive.int == version
        if (isNewest) {
            body = sent.getValue("body").jsonPrimitive.content
            version += 1
        }
        val status = if (isNewest) "saved" else "conflict"
        return DataResult.Success(DataJson.decodeFromString(result, """{"status":"$status","version":$version}"""))
    }

    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> =
        DataResult.Success(emptyList())

    override suspend fun <R> rowsWhere(
        table: String,
        columns: String,
        column: String,
        value: String,
        row: KSerializer<R>,
    ): DataResult<List<R>> {
        if (isOffline) return DataResult.Failure(DataProblem.Offline)
        val chapter = """[{"code":"$value","status":"draft","position":4,"draft_title":"The night porter","draft_version":$version,
            "draft_body":${DataJson.encodeToString(kotlinx.serialization.serializer<String>(), body)},
            "draft_saved_at":"${java.time.Instant.now()}",
            "stories":{"slug":"lift","title":"Under the Lift","chapters":[{"position":1},{"position":2},{"position":3},{"position":4}]}}]"""
        return DataResult.Success(DataJson.decodeFromString(ListSerializer(row), chapter))
    }
}

/** The whole walk; each step fails with its own words. */
fun walkThroughTheEditor() {
    val account = OneChapterAccount()
    val backend = GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account, tables = account)
    val app = openApp(Shot("editor-walk", TopLevelDestination.Write, AppRoute.ChapterEditor("c4")), backend)

    app.waitFor("the chapter") { app.shows(TEXT_FIELD) }

    // Step 1: typing saves by itself, and Bold holds for the words typed after it.
    app.type("The lift stopped. Again")
    app.waitFor("the first save") { account.body == "The lift stopped. Again" }
    app.press("Bold")
    app.type("The lift stopped. Again, twice")
    app.waitFor("bold in the account") { account.body == "The lift stopped. Again, **twice**" }
    // The word count comes back once the cursor leaves the text.
    app.savePicture("editor-writing")
    app.leaveTheField()
    app.waitFor("Saved on screen") { app.showsPart("Saved ·") }

    // Step 2: another device saves first, so nothing is overwritten and the writer is asked.
    account.body = "The stairs went down instead."
    account.version += 1
    app.type("The lift stopped. Again, twice, on seven")
    app.waitFor("the question") { app.shows("Compare versions") }
    assertEquals("The stairs went down instead.", account.body)
    app.savePicture("editor-conflict")
    app.press("Compare versions")
    app.waitFor("this device's text") { app.shows("Keep this one") }
    app.savePicture("editor-compare")
    app.press("Other device")
    app.waitFor("the other text") { app.shows("The stairs went down instead.") }
    app.press("This device")
    app.press("Copy text")
    app.waitFor("the copy") { app.shows("Copied.") }

    // Step 3: this device's text is kept, over the newer version.
    app.press("Keep this one")
    app.waitFor("the kept text") { account.body == "The lift stopped. Again, **twice, on seven**" }

    // Step 4: without a connection the text stays here and says so.
    account.isOffline = true
    app.type("The lift stopped. Again, twice, on seven.")
    app.waitFor("the note") { backend.writingDesk.keptDrafts().size == 1 && app.shows("Offline. Saved on this device.") }
    app.savePicture("editor-offline")
    app.close()
}

/** Puts [words] in the text field with the cursor behind them, as a keyboard does. */
internal fun OpenApp.type(words: String, name: String = TEXT_FIELD) {
    val field = { nodes.first { it.name == name && SemanticsActions.SetText in it.config } }
    field().config[SemanticsActions.RequestFocus].action?.invoke()
    field().config[SemanticsActions.SetText].action?.invoke(AnnotatedString(words))
    letItSettle()
    assertEquals(TextRange(words.length), field().config[SemanticsProperties.TextSelectionRange])
}

internal fun OpenApp.press(name: String) {
    val button = { nodes.firstOrNull { SemanticsActions.OnClick in it.config && it.saysAnywhere(name) } }
    // The buttons over the keyboard fit themselves to the page, so they come with its measuring.
    if (button() == null) lookFor("the button $name") { button() != null }
    checkNotNull(button()).config[SemanticsActions.OnClick].action?.invoke()
    letItSettle()
}

/** Whether some words on screen contain [words]; a row's own words count beside the spoken fact at its end. */
internal fun OpenApp.showsPart(words: String): Boolean = nodes.any { node ->
    val wanted = words.withPlainSpaces()
    wanted in node.name || node.config.getOrNull(SemanticsProperties.Text).orEmpty().any { wanted in it.text.withPlainSpaces() }
}

internal fun OpenApp.shows(words: String): Boolean = nodes.any { it.saysAnywhere(words) }

/** Saves run beside the screen, in real time, so the walk looks again until they are done. */
internal fun OpenApp.waitFor(what: String, isTrue: () -> Boolean) {
    val end = System.currentTimeMillis() + LONGEST_WAIT_IN_MILLIS
    while (!isTrue() && System.currentTimeMillis() < end) {
        Thread.sleep(LOOK_AGAIN_IN_MILLIS)
        letItSettle()
    }
    assertTrue(isTrue(), "Waited for $what; on screen: ${nodes.map { it.name }.filter { it.isNotEmpty() }.toList()}")
}

/** Waits for [what] and measures the page again meanwhile, because what came late has no size yet. */
internal fun OpenApp.lookFor(what: String, isThere: () -> Boolean) = waitFor(what) {
    measureParts()
    isThere()
}

/** The accessible name, or the words shown. */
private val SemanticsNode.name: String
    get() = config.getOrNull(SemanticsProperties.ContentDescription)?.joinToString(" ")?.withPlainSpaces()
        ?: config.getOrNull(SemanticsProperties.Text)?.joinToString(" ") { it.text }?.withPlainSpaces().orEmpty()

internal fun SemanticsNode.saysAnywhere(words: String): Boolean =
    name == words.withPlainSpaces() || children.any { it.saysAnywhere(words) }

/** The two texts in a dialog on a tablet, and on a small phone with very large text. */
fun compareOnOtherScreens() {
    compareOn(Shot("editor-compare-tablet", device = Device.Tablet))
    compareOn(Shot("editor-compare-large", device = Device.SmallPhone, textSize = 2f))
    compareOn(Shot("editor-compare-night", device = Device.PhoneNight, language = "ro"))
}

/** A long chapter whose end changed on another device; both texts open where they start to differ. */
private fun compareOn(shot: Shot) {
    val shared = List(LONG_CHAPTER) { "Paragraph ${it + 1}. The lift in Block C had stopped between two floors." }.joinToString("\n\n")
    val account = OneChapterAccount().apply { body = "$shared\n\nAna took the stairs." }
    val backend = GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account, tables = account)
    val app = openApp(shot.copy(tab = TopLevelDestination.Write, route = AppRoute.ChapterEditor("c4")), backend)
    val field = if (shot.language == "ro") ROMANIAN_TEXT_FIELD else TEXT_FIELD
    val compare = if (shot.language == "ro") "Compară versiunile" else "Compare versions"
    app.waitFor("the chapter") { app.shows(field) }
    account.body = "$shared\n\nAna waited for the lift.\n\nIt never came."
    account.version += 1
    app.type("$shared\n\nAna took the stairs and counted them.", field)
    app.waitFor("the question") { app.shows(compare) }
    app.press(compare)
    app.waitFor("the tabs") { app.shows(if (shot.language == "ro") "Alt dispozitiv" else "Other device") }
    app.press(if (shot.language == "ro") "Alt dispozitiv" else "Other device")
    app.waitFor("the other text") { app.shows("Ana waited for the lift.") }
    app.savePicture(shot.name)
    app.close()
}
