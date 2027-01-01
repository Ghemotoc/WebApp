/*
 * What the editor does besides words and bold (S1-E16-43): footnotes, links, pictures, a play with
 * its cast, a poem, and the layout and kind of a chapter, used the way a finger does.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over ChapterPartsAccount, and the fingers of EditorWalk.
 */
package tech.ghemotoc.android.pictures

import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import java.io.File
import java.time.Instant
import java.util.concurrent.CopyOnWriteArrayList
import kotlin.test.assertTrue
import kotlinx.coroutines.CompletableDeferred
import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.serializer
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.FileUploads
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.TableReads
import tech.ghemotoc.data.WebsiteAnswer
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val TEXT_FIELD = "Chapter text"
private const val PICTURE = "7d0f3c52-93a1-4b7e-8f0e-2b1a6c9d4e55"
private const val PROSE = "The lift stopped between six and seven.\n\nNobody in Block C had ever seen the eleventh floor."

/** A chapter with a list, a link, a footnote and a picture. */
private const val FULL_PROSE = "The lift stopped **between** six and seven, as it had since " +
    "1974[The year the lift was put in.](footnote:).\n\nThe porter kept three things by the door:\n\n- a torch\n- the book\n- " +
    "a [map](https://example.org/map) of the stairs\n\n![A brass lift door between two floors.](picture:$PICTURE)\n\n" +
    "Nobody had seen the eleventh floor[Not even Mrs. Pop, who had seen the rest.](footnote:)."

private const val PLAY = "## Act one\n\n### Scene two\n\n*A stairwell. The lamp is out.*\n\n**Mrs. Pop:** It stopped again.\n\n" +
    "**Dan:** Nobody lives on eleven.\n\n*She knocks on the wall. Somebody knocks back.*"

/** One step in from the edge, as the website writes it. */
private val step = "\u00a0".repeat(4)
private val POEM = "The stairs count us  \n${step}one at a time  \n${step}and never twice.\n\nTen, says the lamp.  \nTwelve, says the door."

private const val CAST = """[{"name":"Mrs. Pop","note":"Keeps the keys"},{"name":"Dan","note":""}]"""

/** An account with one chapter; it does what the editor asks for, unless [isRefusing]. */
private class ChapterPartsAccount(@Volatile var body: String, var layout: String = "prose", private val cast: String = CAST) :
    DatabaseCalls, TableReads {
    @Volatile var version = 1

    @Volatile var isRefusing = false

    /** The functions called and what they were sent, saves left out. */
    val asked = CopyOnWriteArrayList<Pair<String, JsonObject>>()

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        val sent = args ?: JsonObject(emptyMap())
        val answer = when {
            name == "save_chapter_draft" -> {
                body = sent.text("body")
                version += 1
                """{"status":"saved","version":$version}"""
            }
            name == "register_chapter_picture" -> "\"$PICTURE\""
            name == "my_picture_states" -> """{"$PICTURE":{"state":"visible","bucket":"chapter-images","path":"step.jpg"}}"""
            name.startsWith("set_") -> if (isRefusing) "\"not_allowed\"" else "\"ok\""
            else -> return DataResult.Failure(DataProblem.ServerError)
        }
        if (name != "save_chapter_draft") asked += name to sent
        return DataResult.Success(DataJson.decodeFromString(result, answer))
    }

    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> =
        DataResult.Success(emptyList())

    override suspend fun <R> rowsWhere(table: String, columns: String, column: String, value: String, row: KSerializer<R>): DataResult<List<R>> {
        val alignment = if (layout == "poem") "centre" else "left"
        val chapter = """[{"id":"c-4","code":"$value","status":"draft","position":4,"layout":"$layout","poem_alignment":"$alignment",
            "draft_title":"The night porter","draft_version":$version,
            "draft_body":${DataJson.encodeToString(String.serializer(), body)},"draft_saved_at":"${Instant.now()}",
            "stories":{"slug":"lift","title":"Under the Lift","play_cast":$cast,"chapters":[{"position":1},{"position":4}]}}]"""
        return DataResult.Success(DataJson.decodeFromString(ListSerializer(row), chapter))
    }

    /** What the last call of [name] sent as [part]. */
    fun lastSent(name: String, part: String): String? = asked.lastOrNull { it.first == name }?.second?.get(part)?.let {
        (it as? JsonPrimitive)?.content ?: it.toString()
    }

    private fun JsonObject.text(name: String): String = getValue(name).jsonPrimitive.content
}

/** A line to the account's storage that a walk can cut or slow down. */
private class SlowLine : FileUploads {
    @Volatile var isCut = false

    /** While there is one, a photo is on its way until it is completed. */
    @Volatile var wait: CompletableDeferred<Unit>? = null

    override suspend fun send(bucket: String, path: String, bytes: ByteArray): DataResult<Unit> {
        wait?.await()
        return if (isCut) DataResult.Failure(DataProblem.Offline) else DataResult.Success(Unit)
    }
}

/** The whole walk; each part starts with a new chapter. */
fun walkThroughTheEditorsParts() {
    aFootnoteAndALinkGoInTheText()
    aPictureGoesInTheText()
    aPlayHasACast()
    aPoemHasItsOwnButtons()
    theLayoutAndTheKindChange()
    listOf(
        "editor-parts" to ChapterPartsAccount(FULL_PROSE),
        "editor-play" to ChapterPartsAccount(PLAY, "play"),
        "editor-poem" to ChapterPartsAccount(POEM, "poem"),
    ).forEach { (name, account) -> inEachLook(name, account) }
    aWindowInOtherLooks("editor-picture-window", ChapterPartsAccount(PROSE)) { app, add ->
        app.type(PROSE, add.field)
        app.tapOn(add.picture)
        app.answerWithFile(photo())
        app.lookFor("the window") { app.shows(add.altText) }
    }
}

private fun openChapter(shot: Shot, account: ChapterPartsAccount, line: SlowLine = SlowLine()): OpenApp {
    val backend = GhemotocBackend.forTesting(
        FixedSession(isSignedIn = true),
        account,
        files = SamplePhotos,
        tables = account,
        website = { _, _ -> DataResult.Success(WebsiteAnswer(isSuccess = true, body = "{}")) },
        uploads = line,
    )
    return openApp(shot.copy(tab = TopLevelDestination.Write, route = AppRoute.ChapterEditor("c4")), backend)
}

private fun photo() = File("src/test/pictures/photos/step.jpg")

/** The cursor goes behind the text, so what comes next goes there. */
private fun aFootnoteAndALinkGoInTheText() {
    val account = ChapterPartsAccount(PROSE)
    val app = openChapter(Shot("editor-notes"), account)
    app.waitFor("the chapter") { app.shows(TEXT_FIELD) }

    // Step 1: a footnote, then the same one again with other words.
    app.type(PROSE)
    app.tapOn("Footnote")
    app.lookFor("the window") { app.shows("Footnote 1 text") }
    app.savePicture("editor-footnote")
    app.type("Mrs. Pop said she had.", "Footnote 1 text")
    app.tapOn("Done")
    app.waitFor("the footnote") { account.body == "$PROSE[Mrs. Pop said she had.](footnote:)" }
    app.lookFor("the note under the text") { app.shows("1 Mrs. Pop said she had.") }
    app.savePicture("editor-footnote-under-text")
    app.tapOn("1")
    app.lookFor("the footnote again") { app.shows("Remove") }
    app.savePicture("editor-footnote-change")
    app.tapOn("Remove")
    app.waitFor("the text without it") { account.body == PROSE }

    // Step 2: a link on two words; an address without its start is refused in the window.
    app.select("Block C")
    app.tapOn("Link")
    app.lookFor("the address") { app.shows("Web address") }
    app.type("example.org", "Web address")
    app.tapOn("Add link")
    app.lookFor("the reason") { app.shows("Enter a full address starting with http://, https:// or mailto:.") }
    app.savePicture("editor-link-refused")
    app.type("https://example.org", "Web address")
    app.tapOn("Add link")
    app.waitFor("the link") { "[Block C](https://example.org)" in account.body }
    app.close()
}

/** Chooses [words] in the chapter's text. */
private fun OpenApp.select(words: String) {
    val field = nodes.first { SemanticsActions.SetText in it.config && it.config.getOrNull(SemanticsProperties.ContentDescription)?.first() == TEXT_FIELD }
    val start = field.config[SemanticsProperties.EditableText].text.indexOf(words)
    field.config[SemanticsActions.RequestFocus].action?.invoke()
    field.config[SemanticsActions.SetSelection].action?.invoke(start, start + words.length, false)
    letItSettle()
}

private fun aPictureGoesInTheText() {
    val account = ChapterPartsAccount(PROSE)
    val line = SlowLine()
    val app = openChapter(Shot("editor-picture"), account, line)
    app.waitFor("the chapter") { app.shows(TEXT_FIELD) }
    app.type(PROSE)

    // Step 1: without alt text the window says what is missing.
    app.tapOn("Add a picture")
    app.answerWithFile(photo())
    app.lookFor("the window") { app.shows("Alt text") }
    app.savePicture("editor-picture-window")
    app.tapOn("Add")
    app.lookFor("the reason") { app.shows("Write alt text for the picture.") }

    // Step 2: without a connection the photo and the words stay in the window.
    line.isCut = true
    app.type("A flight of stairs.", "Alt text")
    app.tapOn("Add")
    app.lookFor("the failure") { app.shows("No connection. The picture and the alt text stay here.") }
    app.savePicture("editor-picture-offline")

    // Step 3: again, slowly this time, and it stands under the paragraph.
    line.isCut = false
    line.wait = CompletableDeferred()
    app.tapOn("Try again")
    app.lookFor("the wait") { app.shows("Uploading the picture…") }
    app.savePicture("editor-picture-uploading")
    line.wait?.complete(Unit)
    app.waitFor("the picture") { account.body == "$PROSE\n\n![A flight of stairs.](picture:$PICTURE)" }
    app.lookFor("the page") { app.shows("A flight of stairs.") }
    app.savePicture("editor-picture-in-text")

    // Step 4: other words, then no picture.
    app.tapOn("A flight of stairs.")
    app.tapOn("Alt text")
    app.lookFor("the words") { app.shows("Save") }
    app.savePicture("editor-picture-words")
    app.type("The stairs from ten to twelve.", "Alt text")
    app.tapOn("Save")
    app.waitFor("the new words") { "![The stairs from ten to twelve.]" in account.body }
    app.lookFor("the page again") { app.shows("The stairs from ten to twelve.") }
    app.tapOn("The stairs from ten to twelve.")
    app.tapOn("Remove picture")
    app.waitFor("the text alone") { account.body == PROSE }
    app.close()
}

private fun aPlayHasACast() {
    val account = ChapterPartsAccount(PLAY, "play")
    val app = openChapter(Shot("editor-play-cast"), account)
    app.waitFor("the chapter") { app.shows(TEXT_FIELD) }
    app.focusText()
    app.savePicture("editor-play-writing")

    // Step 1: a new name for one of the cast goes into the lines too.
    app.tapOn("More options")
    app.tapOn("Cast")
    app.lookFor("the cast") { app.shows("Add to the cast") }
    app.savePicture("editor-cast")
    app.tapOn("Dan")
    app.lookFor("the character") { app.shows("Change Dan") }
    app.savePicture("editor-cast-character")
    app.type("Daniel", "Name")
    account.isRefusing = true
    app.tapOn("Save")
    app.lookFor("the refusal") { app.shows("Couldn’t save the characters. Try again.") }
    app.savePicture("editor-cast-refused")
    account.isRefusing = false
    app.tapOn("Save")
    app.waitFor("the new name") { "**Daniel:** Nobody lives on eleven." in account.body }
    assertTrue("Daniel" in account.lastSent("set_story_cast", "cast_list").orEmpty())

    // Step 2: the name is taken already.
    app.lookFor("the cast again") { app.shows("Add to the cast") }
    app.tapOn("Add to the cast")
    app.lookFor("an empty character") { app.shows("New character") }
    app.type("mrs. pop", "Name")
    app.tapOn("Save")
    app.lookFor("the reason") { app.shows("Already on the list.") }
    app.close()
}

/** Puts the cursor at the end of the text, so the buttons for the words are there. */
private fun OpenApp.focusText(name: String = TEXT_FIELD) {
    val field = nodes.first { SemanticsActions.SetText in it.config && it.config.getOrNull(SemanticsProperties.ContentDescription)?.first() == name }
    field.config[SemanticsActions.RequestFocus].action?.invoke()
    letItSettle()
    measureParts()
}

private fun aPoemHasItsOwnButtons() {
    val account = ChapterPartsAccount(POEM, "poem")
    val app = openChapter(Shot("editor-poem-buttons"), account)
    app.waitFor("the chapter") { app.shows(TEXT_FIELD) }
    app.focusText()
    app.savePicture("editor-poem-writing")
    app.select("Twelve")
    app.tapOn("Indent")
    app.waitFor("the last line further in") { account.body.endsWith("  \n${step}Twelve, says the door.") }
    app.tapOn("Center")
    app.waitFor("the lines at the left") { account.lastSent("set_chapter_poem_alignment", "alignment") == "left" }
    account.isRefusing = true
    app.tapOn("Center")
    app.lookFor("the refusal") { app.shows("Couldn’t change the alignment. Try again.") }
    app.savePicture("editor-poem-refused")
    app.close()
}

private fun theLayoutAndTheKindChange() {
    val account = ChapterPartsAccount(POEM)
    val app = openChapter(Shot("editor-layout"), account)
    app.waitFor("the chapter") { app.shows(TEXT_FIELD) }
    app.tapOn("More options")
    app.tapOn("Layout")
    app.lookFor("the layouts") { app.showsPart("Acts and scenes") }
    app.savePicture("editor-layout")
    account.isRefusing = true
    app.tapOn("Poem")
    app.lookFor("the refusal") { app.shows("Couldn’t change the layout. Try again.") }
    app.savePicture("editor-layout-refused")
    account.isRefusing = false
    app.tapOn("Poem")
    app.waitFor("the poem") { account.lastSent("set_chapter_layout", "chapter_layout") == "poem" }

    // A poem has one more thing to choose in the same window.
    app.lookFor("the page") { app.shows(TEXT_FIELD) }
    app.tapOn("More options")
    app.tapOn("Layout")
    app.lookFor("line numbers") { app.showsPart("Line numbers") }
    app.savePicture("editor-layout-poem")
    app.tapOn("Line numbers")
    app.waitFor("the numbers") { account.asked.any { it.first == "set_chapter_line_numbers" } }
    app.tapOn("Close")

    app.lookFor("the page") { app.shows(TEXT_FIELD) }
    app.tapOn("More options")
    app.tapOn("Kind")
    app.lookFor("the kinds") { app.shows("Epilogue") }
    app.savePicture("editor-kind")
    app.tapOn("Epilogue")
    app.waitFor("the epilogue") { account.lastSent("set_chapter_kind", "chapter_kind") == "epilogue" }
    app.close()
}

/** The page of [account] on each screen, with the buttons for its words. */
private fun inEachLook(name: String, account: ChapterPartsAccount) = looksOf(name).forEach { shot ->
    val app = openChapter(shot, account)
    val field = namesIn(shot).field
    app.waitFor("the chapter") { app.shows(field) }
    app.waitForPhotos()
    app.savePicture(shot.name)
    if (shot.device == Device.SmallPhone || shot.textSize > 1f) {
        app.focusText(field)
        app.savePicture("${shot.name}-writing")
    }
    app.close()
}

/** A window over the page on each screen; [open] brings it there. */
private fun aWindowInOtherLooks(name: String, account: ChapterPartsAccount, open: (OpenApp, Names) -> Unit) =
    looksOf(name).drop(1).forEach { shot ->
        val app = openChapter(shot, account)
        val names = namesIn(shot)
        app.waitFor("the chapter") { app.shows(names.field) }
        open(app, names)
        app.savePicture(shot.name)
        app.close()
    }

/** By day, at night, on a tablet, on a small phone in Romanian and with the largest text. */
private fun looksOf(name: String): List<Shot> = listOf(
    Shot(name),
    Shot("$name-night", device = Device.PhoneNight),
    Shot("$name-tablet", device = Device.Tablet),
    Shot("$name-ro-small", device = Device.SmallPhone, language = "ro"),
    Shot("$name-large", textSize = 2f),
)

/** What the walk looks for, in the language of the screen. */
private class Names(val field: String, val picture: String, val altText: String)

private fun namesIn(shot: Shot): Names =
    if (shot.language == "ro") Names("Textul capitolului", "Adaugă o imagine", "Text alternativ") else Names(TEXT_FIELD, "Add a picture", "Alt text")
