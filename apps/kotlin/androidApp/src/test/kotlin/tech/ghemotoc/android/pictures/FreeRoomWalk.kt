/*
 * The free room of an empty page under tabs that float over it, as on an iPhone (S1-E16-79, S1-E16-80): the
 * big words stand at one height on every tab, the buttons stand over the tabs, and nothing stays behind them.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() with one tab and no Android frame, over the sample answers.
 */
package tech.ghemotoc.android.pictures

import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsNode
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import kotlin.math.abs
import kotlin.test.assertTrue
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.continuing.ContinueReadingKeeper
import tech.ghemotoc.ui.continuing.LocalContinueReading
import tech.ghemotoc.ui.navigation.AppNavigator
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.TabRoot
import tech.ghemotoc.ui.navigation.TopLevelDestination

/** An iPhone's tabs with the strip under them, in pixels of the pictures' phones (83 at two pixels each). */
private const val FLOATING_TABS = 166

/** Two heights in whole pixels may differ by this. */
private const val NEAR_ENOUGH = 2
private const val LARGEST = 2f

/** One empty page. @property button the last button under its message. @property hasBar a story to continue waits. */
private class EmptyPage(val tab: TopLevelDestination, val person: String, val button: String, val hasBar: Boolean = false)

private val emptyPages = listOf(
    EmptyPage(TopLevelDestination.Profile, "visitor", "Log in"),
    EmptyPage(TopLevelDestination.Library, "visitor", "Join free"),
    EmptyPage(TopLevelDestination.Library, "teacher", "Make a bookshelf", hasBar = true),
)

/** Only phones have the Continue bar: on a tablet the menu at the side carries the story. */
private val phones = setOf(Device.SmallPhone, Device.Phone)

/** Nothing is opened from these pages, so the navigator does nothing. */
private object StaysHere : AppNavigator {
    override fun open(route: AppRoute) = Unit

    override fun back() = Unit
}

/** One tab as an iPhone hosts it: no frame around it, so the page itself meets the bars. */
@Composable
internal fun TabUnderFloatingTabs(tab: TopLevelDestination, backend: GhemotocBackend) {
    val scope = rememberCoroutineScope()
    val keeper = remember { ContinueReadingKeeper(scope, backend) }
    CompositionLocalProvider(LocalContinueReading provides keeper, LocalAppNavigator provides StaysHere) { TabRoot(tab) }
}

/** Everything about the free room, in one go. */
internal fun walkThroughTheFreeRoom() {
    emptyPages.forEach { page ->
        theButtonsStandOverTheTabs(page, Device.SmallPhone)
        theButtonsStandOverTheTabs(page, Device.Phone)
        nothingStaysBehindTheTabs(page)
    }
    theWordsStandAtOneHeight(Device.SmallPhone)
    theWordsStandAtOneHeight(Device.Phone)
    theWordsStandAtOneHeight(Device.UprightTablet)
    theWordsStandAtOneHeight(Device.Tablet)
}

private fun open(page: EmptyPage, device: Device, textSize: Float = 1f): OpenApp {
    val database = SampleDatabase(page.person, live = null, instead = nothingYet)
    val backend = GhemotocBackend.forTesting(FixedSession(isSignedIn = page.person != "visitor"), database, files = SamplePhotos, tables = database)
    val app = openApp(Shot("free-room", page.tab, device = device, textSize = textSize, testPage = TestPage.FloatingTabs), backend)
    app.lookFor("${page.button} on ${page.tab}") { app.lastButton(page) != null }
    if (page.hasBar && device in phones) app.lookFor("the Continue bar on ${page.tab}") { app.continueBar() != null }
    return app
}

private fun SemanticsNode.says(words: String): Boolean =
    SemanticsActions.OnClick in config && config.getOrNull(SemanticsProperties.Text).orEmpty().joinToString(" ") { it.text } == words

private fun OpenApp.lastButton(page: EmptyPage): SemanticsNode? = controls.filter { it.says(page.button) }.maxByOrNull { it.positionInRoot.y }

private fun OpenApp.continueBar(): SemanticsNode? = controls.firstOrNull {
    it.config.getOrNull(SemanticsProperties.ContentDescription).orEmpty().any { name -> name.startsWith("Continue ") }
}

private fun SemanticsNode.foot(): Float = positionInRoot.y + size.height

/** From tab to tab the eye finds the first word at the same place. */
private fun theWordsStandAtOneHeight(device: Device) {
    val tops = emptyPages.associateWith { page ->
        val app = open(page, device)
        app.measureParts()
        app.headings.last().positionInRoot.y.also { app.close() }
    }
    val spread = tops.values.max() - tops.values.min()
    assertTrue(spread <= NEAR_ENOUGH, "The words start at ${tops.map { (page, top) -> "${page.tab} for ${page.person}: $top" }} on $device.")
}

/** Tabs over the foot push the buttons up by their whole height. */
private fun theButtonsStandOverTheTabs(page: EmptyPage, device: Device) {
    val app = open(page, device)
    app.measureParts()
    val without = checkNotNull(app.lastButton(page)).foot()
    app.coverTheFoot(FLOATING_TABS)
    val moved = without - checkNotNull(app.lastButton(page)).foot()
    app.savePicture("free-room-${page.tab.route}-${page.person}-$device")
    assertTrue(abs(moved - FLOATING_TABS) <= NEAR_ENOUGH, "${page.tab} for ${page.person} on $device moved $moved pixels.")
    app.close()
}

/** With the largest text the page scrolls until its last button stands over the tabs and the Continue bar. */
private fun nothingStaysBehindTheTabs(page: EmptyPage) {
    val app = open(page, Device.SmallPhone, LARGEST)
    app.coverTheFoot(FLOATING_TABS)
    app.scrollToFoot()
    app.measureParts()
    val screen = checkNotNull(app.lastButton(page)).root().size.height
    val end = app.continueBar()?.positionInRoot?.y ?: (screen - FLOATING_TABS).toFloat()
    val foot = checkNotNull(app.lastButton(page)).foot()
    app.savePicture("free-room-${page.tab.route}-${page.person}-largest-foot")
    assertTrue(foot <= end, "${page.button} ends at $foot, behind what begins at $end.")
    app.close()
}

/** The whole page this part belongs to. */
private fun SemanticsNode.root(): SemanticsNode = parent?.root() ?: this
