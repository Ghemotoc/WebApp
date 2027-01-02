/*
 * The bar above a phone's tabs that goes on with a story (S1-E16-48): where it shows, what it opens,
 * and that the page's last row and an Undo stand clear of it. It takes the pictures too.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over the recorded answers of a member who is in a story.
 */
package tech.ghemotoc.android.pictures

import android.graphics.BitmapFactory
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsNode
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import java.io.File
import kotlin.math.roundToInt
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.double
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.core.database.GetChapterRpc
import tech.ghemotoc.core.database.SaveReadingPositionRpc
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.TableReads
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination
import tech.ghemotoc.ui.theme.GhemotocLightColors

private const val LARGEST = 2f
private const val STORY = "The Salt Mine Choir"
private const val BAR = "Continue $STORY, Chapter 3, 6 min left"
private const val CARDS = "my_discover_cards {}"
private const val PLACE = """my_place_in_chapter {"chapter_code":"smp00103","story_slug":"sample-1"}"""
private const val STOPPED_AT = 40
private val LONG_TEXT = (1..40).joinToString("\n\n") { "Paragraph $it. " + "The lift in Block C had stopped between two floors. ".repeat(it % 5 + 1) }
private const val GO_BACK = "Go back there"
private const val LONG_TITLE = "The Unabridged Chronicle of the Forty Singing Miners of Slănic"

private val withBar = listOf(TopLevelDestination.Library, TopLevelDestination.Write, TopLevelDestination.Profile)

/** The story as my_discover_cards() sends it. */
private fun cards(title: String = STORY): String =
    """{"continue_reading":{"story":{"id":"s1","slug":"sample-1","title":"$title","language_code":"en","chapter_count":6,
    "writer":{"handle":"adult_writer","display_name":"Lia Scrie","rank":null},"cover":{"kind":"automatic"}},
    "place":{"chapter_code":"smp00103","percent":40,"kind":"chapter","kind_number":3,"next_code":"smp00104"}},"draft":null,"may_write":true}"""

/** The app of [person], the pictures' reader unless another is named; [cards] in place of their own story to continue. */
private fun open(shot: Shot, cards: String? = null, person: String = "teacher"): OpenApp {
    val database = SampleDatabase(person, live = null, instead = cards?.let { mapOf(CARDS to it) }.orEmpty())
    return openApp(shot, GhemotocBackend.forTesting(FixedSession(isSignedIn = true), database, files = SamplePhotos, tables = database))
}

/** Everything about the bar, in one go. */
internal fun walkWithTheContinueBar() {
    itShowsOnThreeFirstPages()
    homesCardShowsHowMuchIsRead()
    itOpensTheChapterWhereTheReaderStopped()
    theListOfChaptersOffersThePlace()
    itStaysAwayElsewhere()
    theLastRowStandsClearOfIt()
    anUndoStandsAboveIt()
    aLongTitleTakesTwoLinesOnlyInLargeText()
    pictureIt()
}

private fun itShowsOnThreeFirstPages() = withBar.forEach { tab ->
    val app = open(Shot("continue-bar", tab))
    app.lookFor("the bar on $tab") { app.bar(BAR) != null }
    assertEquals(1, app.nodes.count { it.saysContinue() }, "A screen reader finds one control on $tab.")
    app.savePicture("continue-bar-${tab.route}")
    app.close()
}

/** The card on Home has a bar as wide as what is read, from the side where reading starts (S1-E16-55). */
private fun homesCardShowsHowMuchIsRead() = listOf("en", "ar").forEach { language ->
    val name = "home-reading-bar-$language"
    val app = open(Shot(name, language = language), cards())
    app.lookFor("the card in $language") { app.nodes.any { it.isBarFor(STORY) } }
    app.savePicture(name)
    val drawn = BitmapFactory.decodeFile(File(PICTURES_FOLDER, "$name.png").path)
    val ink = GhemotocLightColors.heading.toArgb()
    val track = GhemotocLightColors.border.toArgb()
    // The only line of the page with both colors over more than half of its width.
    val line = (0 until drawn.height).map { y -> (0 until drawn.width).map { x -> drawn.getPixel(x, y) } }
        .firstOrNull { row -> ink in row && track in row && row.count { it == ink || it == track } > drawn.width / 2 }
    assertTrue(line != null, "No bar in $language.")
    val read = line.count { it == ink }.toFloat() / line.count { it == ink || it == track }
    assertTrue(read in 0.37f..0.43f, "40 percent is read, the bar in $language shows $read.")
    val startsAtTheRight = line.indexOf(track) < line.indexOf(ink)
    assertEquals(language == "ar", startsAtTheRight, "The bar in $language starts at the wrong side.")
    app.close()
}

/** Where Continue put the last paragraph on screen; "Go back there" has to put it at the same height. */
private var topAfterContinue: Pair<String, Int>? = null

/** The lowest paragraph that begins on screen, and its height. */
private fun OpenApp.topOfLastPart(): Pair<String, Int> = nodes
    .mapNotNull { node ->
        val words = node.config.getOrNull(SemanticsProperties.Text)?.joinToString("")?.takeIf { it.startsWith("Paragraph") }
        words?.let { it.substringBefore('.') to node.positionInRoot.y.roundToInt() }
    }
    .filter { (_, top) -> top > 0 }
    .maxBy { (_, top) -> top }

/** A reader who stopped at [STOPPED_AT] percent; [saved] is every place the app saves. */
private class StoppedReader(private val own: SampleDatabase) : DatabaseCalls by own, TableReads by own {
    val saved = mutableListOf<Int>()

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        if (name == SaveReadingPositionRpc.NAME) saved += checkNotNull(args?.get("read_percent")).jsonPrimitive.double.roundToInt()
        val answer = own.call(name, args, result)
        if (name != GetChapterRpc.NAME) return answer
        // The recorded chapter fits on one screen, so this one is longer.
        val chapter = (answer as DataResult.Success).value as JsonObject
        val long = JsonObject(chapter + ("body" to JsonPrimitive(LONG_TEXT)))
        return DataResult.Success(DataJson.decodeFromJsonElement(result, long))
    }
}

private fun stoppedReader() = StoppedReader(SampleDatabase("teacher", live = null, instead = mapOf(CARDS to cards(), PLACE to """{"percent":$STOPPED_AT}""")))

private fun open(shot: Shot, reader: StoppedReader): OpenApp =
    openApp(shot, GhemotocBackend.forTesting(FixedSession(isSignedIn = true), reader, files = SamplePhotos, tables = reader))

/** Continue opens the page the reader left, asks nothing, and the place is the same one afterwards. */
private fun itOpensTheChapterWhereTheReaderStopped() {
    val reader = stoppedReader()
    val app = open(Shot("continue-bar", TopLevelDestination.Library), reader)
    app.tapOn(BAR)
    app.lookFor("the chapter") { app.shows("Contents") || app.showsPart("Chapter 3") }
    assertEquals(0, app.nodes.count { it.saysContinue() }, "The reader has no bar.")
    app.measureParts()
    assertFalse(app.shows(GO_BACK), "Continue asks nothing.")
    app.savePicture("continue-opens-at-the-place")
    topAfterContinue = app.topOfLastPart()
    app.pauseAndReturn()
    app.waitFor("the place to be saved") { reader.saved.isNotEmpty() }
    assertEquals(listOf(STOPPED_AT), reader.saved.distinct(), "The place moved.")
    // Turned, the page stays near it and still asks nothing.
    app.turn()
    app.measureParts()
    assertFalse(app.shows(GO_BACK), "A turned phone asks nothing.")
    app.close()
}

/** From anywhere else the chapter opens at its start; one press goes to the same page. */
private fun theListOfChaptersOffersThePlace() {
    val reader = stoppedReader()
    val app = open(Shot("continue-offer", route = AppRoute.Chapter("sample-1", "smp00103")), reader)
    app.lookFor("the offer") { app.shows(GO_BACK) }
    app.savePicture("continue-offer")
    assertEquals(emptyList(), reader.saved, "Opening a chapter saves nothing.")
    app.tapOn(GO_BACK)
    app.measureParts()
    app.savePicture("continue-went-back")
    assertEquals(topAfterContinue, app.topOfLastPart(), "Continue and Go back there stop at different lines.")
    app.pauseAndReturn()
    app.waitFor("the place to be saved") { reader.saved.isNotEmpty() }
    assertEquals(listOf(STOPPED_AT), reader.saved.distinct(), "The place moved.")
    app.close()
}

private fun itStaysAwayElsewhere() {
    val nothingBegun = """{"continue_reading":null,"draft":null,"may_write":true}"""
    val away = mapOf(
        "Home, which has a card" to open(Shot("away")),
        "a page behind the first one" to open(Shot("away", TopLevelDestination.Library, AppRoute.Following)),
        "a tablet" to open(Shot("away", TopLevelDestination.Library, device = Device.Tablet)),
        "a member who is in no story" to open(Shot("away", TopLevelDestination.Library), nothingBegun),
    )
    away.forEach { (place, app) ->
        app.measureParts()
        assertEquals(null, app.bar(BAR), "No bar on $place.")
        app.close()
    }
    // Who may not write can still read, so the bar stays.
    val off = open(Shot("continue-bar", TopLevelDestination.Write), cards(), person = "kid_14_waiting")
    off.lookFor("the bar while writing is off") { off.nodes.any { it.saysContinue() } }
    off.close()
}

private fun theLastRowStandsClearOfIt() = listOf(1f, LARGEST).forEach { size ->
    withBar.forEach { tab ->
        val app = open(Shot("continue-bar", tab, textSize = size))
        app.lookFor("the bar on $tab") { app.nodes.any { it.saysContinue() } }
        // The page's end moves once the bar is measured, so it is looked for again.
        repeat(2) {
            app.scrollToFoot()
            app.measureParts()
        }
        app.savePicture("continue-bar-${tab.route}-foot-$size")
        val bar = app.nodes.first { it.saysContinue() }
        // A list keeps rows that left the screen for later; those aren't placed.
        val rows = app.nodes.filter { SemanticsActions.OnClick in it.config && it.id != bar.id && it.isInAPage() && it.layoutInfo.isPlaced }
        val last = rows.maxBy { it.boundsInWindow.bottom }
        val lowest = last.boundsInWindow.bottom
        assertTrue(lowest <= bar.boundsInWindow.top, "The last row on $tab at $size, ${last.config.getOrNull(SemanticsProperties.Text)}, ends at $lowest, the bar starts at ${bar.boundsInWindow.top}.")
        app.close()
    }
}

/** A writer who is also in a story. */
private class WriterInAStory(private val own: OwnStoryAccount) : DatabaseCalls, TableReads by own {
    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> =
        if (name == "my_discover_cards") DataResult.Success(DataJson.decodeFromString(result, cards())) else own.call(name, args, result)
}

private fun anUndoStandsAboveIt() = listOf(1f to "continue-bar-undo", LARGEST to "continue-bar-undo-largest").forEach { (size, name) ->
    val account = WriterInAStory(OwnStoryAccount(storyRow("Harbor lights")))
    val shot = Shot("continue-bar", TopLevelDestination.Write, AppRoute.StorySettings("harbor"), textSize = size)
    val app = openApp(shot, GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account, tables = account))
    app.tapOn("Delete story")
    app.lookFor("the question") { app.shows("Keep the story") }
    app.type("Harbor lights", "Type the title to delete it")
    app.tapOn("Delete the story")
    app.lookFor("Undo over the bar") { app.shows("Undo") && app.nodes.any { it.saysContinue() } }
    app.savePicture(name)
    val undo = app.nodes.last { it.saysAnywhere("Undo") }.boundsInWindow
    val bar = app.nodes.first { it.saysContinue() }.boundsInWindow
    assertTrue(undo.bottom <= bar.top, "Undo ends at ${undo.bottom}, the bar starts at ${bar.top}.")
    app.close()
}

/** At normal size a long title ends in "…"; in large text it gets a second line and the bar grows. */
private fun aLongTitleTakesTwoLinesOnlyInLargeText() {
    fun barHeight(title: String, size: Float): Float {
        val app = open(Shot("continue-bar", TopLevelDestination.Library, textSize = size), cards(title))
        app.lookFor("the bar for $title") { app.nodes.any { it.isBarFor(title) } }
        val height = app.nodes.first { it.isBarFor(title) }.boundsInWindow.height
        app.close()
        return height
    }
    assertEquals(barHeight("Poppy", 1f), barHeight(LONG_TITLE, 1f), "One line at normal size.")
    assertTrue(barHeight(LONG_TITLE, LARGEST) > barHeight("Poppy", LARGEST), "Two lines in large text.")
}

/** The looks the designers check. */
private fun pictureIt() {
    val library = Shot("continue-bar", TopLevelDestination.Library)
    listOf(
        library.copy(name = "continue-bar-night", device = Device.PhoneNight),
        library.copy(name = "continue-bar-small", device = Device.SmallPhone),
        library.copy(name = "continue-bar-largest", textSize = LARGEST),
        library.copy(name = "continue-bar-largest-small", textSize = LARGEST, device = Device.SmallPhone),
        library.copy(name = "continue-bar-de-largest", language = "de", textSize = LARGEST),
        library.copy(name = "continue-bar-ro", language = "ro"),
        library.copy(name = "continue-bar-right-to-left", language = "ar"),
    ).forEach { shot ->
        val app = open(shot, cards(LONG_TITLE))
        app.lookFor("the bar in ${shot.name}") { app.nodes.any { it.isBarFor(LONG_TITLE) } }
        app.savePicture(shot.name)
        if (shot.name == "continue-bar-small") theOtherLibraryTabs(app)
        if (shot.language == "ar") assertContinueAtTheLeft(app, File(PICTURES_FOLDER, "${shot.name}.png"))
        app.close()
    }
    val short = open(library.copy(textSize = LARGEST), cards())
    short.lookFor("the bar for $STORY") { short.nodes.any { it.saysContinue() } }
    short.savePicture("continue-bar-largest-short-title")
    short.close()
}

/** In a right-to-left language the words change sides (criterion 8). Only "Continue" has the link color. */
private fun assertContinueAtTheLeft(app: OpenApp, picture: File) {
    val bar = app.nodes.first { it.isBarFor(LONG_TITLE) }.boundsInWindow
    val drawn = BitmapFactory.decodeFile(picture.path)
    val link = GhemotocLightColors.link.toArgb()
    val columns = (bar.left.toInt() until bar.right.toInt()).filter { x ->
        (bar.top.toInt() until bar.bottom.toInt()).any { y -> drawn.getPixel(x, y) == link }
    }
    assertTrue(columns.isNotEmpty() && columns.max() < bar.center.x, "Continue stands at the left, but its color is at $columns.")
}

private fun OpenApp.bar(name: String): SemanticsNode? = nodes.firstOrNull { name in it.spokenNames() }

private fun SemanticsNode.spokenNames(): List<String> = config.getOrNull(SemanticsProperties.ContentDescription).orEmpty()

private fun SemanticsNode.isBarFor(title: String): Boolean = spokenNames().any { title in it } && SemanticsActions.OnClick in config

private fun SemanticsNode.saysContinue(): Boolean = spokenNames().any { it.startsWith("Continue $STORY") } && SemanticsActions.OnClick in config

/** Part of what scrolls, unlike the tabs and the buttons of a bar. */
private fun SemanticsNode.isInAPage(): Boolean =
    generateSequence(parent) { it.parent }.any { SemanticsProperties.VerticalScrollAxisRange in it.config }

/** Lists and History have the bar too. */
private fun theOtherLibraryTabs(app: OpenApp) = listOf("Lists", "History").forEach { name ->
    app.tapOn(name)
    assertTrue(app.nodes.any { it.isBarFor(LONG_TITLE) }, "$name has no bar.")
    app.savePicture("continue-bar-${name.lowercase()}")
}
