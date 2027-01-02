/*
 * The bridge between the iPhone's SwiftUI tab bar and navigation and the shared screens
 * (APPS-IOS-1; pushed screens since APPS-IOS-4, APPS Apple).
 * Who calls it: RootTabView.swift and NavigationHost.swift in iosApp, through the SharedUi framework
 * (Swift sees these functions as PhoneShellBridgeKt.<name>).
 * What it calls next: TopLevelDestination and AppRoute for the tabs and routes, GhemotocTheme for the
 * new look (APPS-2c), LocalAppNavigator so screens can open other screens, LocalGhemotocBackend so they
 * reach the database (APPS-IOS-9), and TabRoot(),
 * SearchRoot() and RouteScreen() in commonMain for what each screen shows.
 *
 * Why the tab bar and navigation are SwiftUI and not Compose: Robert wants Apple's own tab bar and
 * navigation (Liquid Glass, back swipe) on iPhone (ADR 0017; 1 Dec 2026). So SwiftUI draws the bars and
 * keeps each tab's stack of screens, and every screen in a stack hosts one Compose screen made here.
 * A shared screen opens another through LocalAppNavigator; on iPhone that hands the route's key to
 * Swift, which pushes it onto the tab's NavigationStack. Search sits apart from the four tabs
 * (Robert, 4 Dec 2026 and 1 Jan 2027).
 */
package tech.ghemotoc.ui.navigation

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshotFlow
import androidx.compose.ui.Modifier
import androidx.compose.ui.window.ComposeUIViewController
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.ExperimentalResourceApi
import platform.UIKit.UIViewController
import tech.ghemotoc.ui.continuing.ContinueReadingKeeper
import tech.ghemotoc.ui.continuing.FollowReading
import tech.ghemotoc.ui.continuing.LocalContinueReading
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.data.backendForScreens
import tech.ghemotoc.ui.menu.LocalMenuShelves
import tech.ghemotoc.ui.platform.returnedFromAddress
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.search.AppleSearch
import tech.ghemotoc.ui.search.AppleSearchShown
import tech.ghemotoc.ui.search.LocalAppleSearch
import tech.ghemotoc.ui.teamtexts.FollowTeamTexts
import tech.ghemotoc.ui.theme.GhemotocTheme

/**
 * The tabs of the iPhone's tab bar, in the order they are drawn.
 *
 * @return every [TopLevelDestination], in declaration order (Home, Library, Write, Profile).
 */
fun phoneTabs(): List<TopLevelDestination> = TopLevelDestination.entries.toList()

/**
 * The route of the tab the app opens on, so Swift never types a route itself.
 *
 * @return [TopLevelDestination.start]'s route.
 */
fun startTabRoute(): String = TopLevelDestination.start.route

/**
 * Checks a tab route the phone saved earlier (for example before an update) against today's tabs.
 *
 * @param route the saved route, or null when nothing was saved.
 * @return true when a tab with that route still exists.
 */
fun isKnownTabRoute(route: String?): Boolean = TopLevelDestination.fromRoute(route) != null

/**
 * Checks a pushed screen's key the phone saved earlier against today's routes, so an old saved
 * stack never pushes a screen that no longer exists.
 *
 * @param routeKey the saved [AppRoute.key].
 * @return true when [AppRoute.fromKey] understands it.
 */
fun isKnownRouteKey(routeKey: String): Boolean = AppRoute.fromKey(routeKey) != null

/**
 * Says whether a pushed screen takes the whole screen, so SwiftUI hides the tabs.
 *
 * @param routeKey the screen's [AppRoute.key].
 * @param isPad true on an iPad, where a chat and a thread keep the tabs.
 * @return true for the reader.
 */
fun hidesTabs(routeKey: String, isPad: Boolean): Boolean {
    val route = AppRoute.fromKey(routeKey) ?: return false
    return if (isPad) route.hidesSideMenu else route.isFullScreen
}

/**
 * The iPhone's [AppNavigator]: it passes each request to the Swift navigation stack it belongs to.
 *
 * @param openRouteKey pushes the screen for a route key onto this stack (Swift).
 * @param goBack pops the top screen off this stack (Swift).
 */
internal class PhoneNavigator(
    private val openRouteKey: (String) -> Unit,
    private val goBack: () -> Unit,
) : AppNavigator {
    /** Hands the route's key to Swift, which pushes the screen with Apple's own animation. */
    override fun open(route: AppRoute) = openRouteKey(route.key)

    /** Asks Swift to go back one screen, as the back swipe does. */
    override fun back() = goBack()
}

/** Where the tabs stand now. Every hosted screen reads it, so it changes with Apple's own menu. */
private var sideMenu by mutableStateOf(SideMenu.None)

/**
 * Tells the shared screens where Apple's tabs stand (S1-E16-18g), so Home leaves out what the iPad's
 * menu already shows. Swift calls it each time the tabs move.
 *
 * @param isInMenu true while the iPad's menu is open beside the page.
 * @param isAtTop true while the tabs stand at the top of an iPad. Both are false on iPhone.
 */
fun tabsMoved(isInMenu: Boolean, isAtTop: Boolean) {
    sideMenu = when {
        isInMenu -> SideMenu.Open
        isAtTop -> SideMenu.TabsOnTop
        else -> SideMenu.None
    }
}

/**
 * The pages that only the iPad's menu has beside the tabs and Search: Inbox and Together.
 *
 * @return them in the menu's order.
 */
fun menuOnlyPages(): List<MenuPage> = listOf(MenuPage.Inbox, MenuPage.Together)

/**
 * The story to continue, one for every tab, so the bar and the iPad's menu agree.
 * Made on first use, after connectPhoneBackend() ran at launch, and kept for the app's life.
 */
internal val continueReading: ContinueReadingKeeper by lazy { ContinueReadingKeeper(MainScope(), backendForScreens) }

/** The words under an iPhone's tabs, the same for every page. An iPad never draws them from here. */
private val tabWords = TabWords()

/** Tells Swift now and each time the words under the tabs come or go, for the app's life. */
fun watchTabWords(onWords: (Boolean) -> Unit) {
    MainScope().launch { snapshotFlow { tabWords.areShown }.collect { onWords(it) } }
}

/** Another tab opened: its icons stand alone again. */
fun hideTabWords() = tabWords.hide()

/**
 * Hosts one shared screen with what every hosted screen needs: the theme and the navigator.
 * Each hosted screen is its own Compose tree, so each needs both around it.
 *
 * @param navigator the stack this screen belongs to.
 * @param route the screen when it was opened on top of a tab; a chapter moves the story to continue.
 * @param screen the screen itself.
 * @return a UIKit view controller for SwiftUI to place.
 */
internal fun hostedScreen(navigator: AppNavigator, route: AppRoute? = null, screen: @Composable () -> Unit): UIViewController =
    ComposeUIViewController {
        // Step 1: the new look's colours and type; day or night follows the phone (GhemotocTheme).
        GhemotocTheme {
            // Step 2: lets the screen open other screens on this stack, and reach the database built
            // at launch (or the stand-in that answers "could not load" when the build has none).
            CompositionLocalProvider(
                LocalAppNavigator provides navigator,
                LocalGhemotocBackend provides backendForScreens,
                // Apple's navigation bar has the Back button.
                LocalDrawsBackButton provides false,
                // Search is a tab of its own (RootTabView.swift).
                LocalHasSearchTab provides true,
                LocalSideMenu provides sideMenu,
                // The bar above an iPhone's tabs (TabRoot).
                LocalContinueReading provides continueReading,
                // The iPad's menu has the shelves opened last; an iPhone has no menu (MenuBridge.kt).
                LocalMenuShelves provides padMenu?.shelves,
            ) {
                FollowTeamTexts()
                // Step 3: once the reader closes, the story to continue moves on.
                FollowReading(route, continueReading)
                // Step 4: a pull past the page's end brings the words under an iPhone's tabs.
                Box(Modifier.fillMaxSize().showsTabWords(tabWords)) { screen() }
            }
        }
    }

/**
 * Hosts the first page of a place. While an iPad's tabs stand at the top, its buttons go into Apple's
 * bar, on the line of those tabs, and the page starts right under it (S1-E16-68). With the menu open and
 * on an iPhone it draws its own bar.
 *
 * @param appleBar what the page puts into Apple's bar; Swift keeps it and hands it back each press.
 * @param onBar hears the page's buttons now and each time they change.
 */
internal fun hostedPlace(
    navigator: AppNavigator,
    appleBar: AppleBar,
    onBar: (AppleBarShown) -> Unit,
    screen: @Composable () -> Unit,
): UIViewController = hostedScreen(navigator) {
    TellsAppleBar(appleBar, onBar)
    CompositionLocalProvider(
        LocalAppleBar provides appleBar.takeIf { LocalSideMenu.current == SideMenu.TabsOnTop },
        content = screen,
    )
}

/**
 * A UIKit view controller that shows the root screen of one tab.
 * SwiftUI makes one per tab and keeps it, so each tab keeps its scroll position and state.
 *
 * @param destination which tab.
 * @param openRouteKey pushes a screen onto this tab's stack, given its route key.
 * @param goBack pops the top screen off this tab's stack.
 * @return the view controller hosting [TabRoot] for that tab.
 */
fun TabRootViewController(
    destination: TopLevelDestination,
    openRouteKey: (String) -> Unit,
    goBack: () -> Unit,
    appleBar: AppleBar,
    onBar: (AppleBarShown) -> Unit,
): UIViewController = hostedPlace(PhoneNavigator(openRouteKey, goBack), appleBar, onBar) {
    TabRoot(destination = destination, modifier = Modifier.fillMaxSize())
}

/**
 * A UIKit view controller that shows the Search screen, opened from the tab bar's Search button.
 *
 * @param openRouteKey pushes a screen onto Search's stack, given its route key.
 * @param goBack pops the top screen off Search's stack.
 * @param appleSearch Apple's own field at the foot of an iPhone, or null on an iPad, where the page draws ours.
 * @param onSearch hears what Apple's field shows now and each time the page changes it.
 * @return the view controller hosting [SearchRoot].
 */
fun SearchRootViewController(
    openRouteKey: (String) -> Unit,
    goBack: () -> Unit,
    appleBar: AppleBar,
    onBar: (AppleBarShown) -> Unit,
    appleSearch: AppleSearch?,
    onSearch: (AppleSearchShown) -> Unit,
): UIViewController = hostedPlace(PhoneNavigator(openRouteKey, goBack), appleBar, onBar) {
    LaunchedEffect(appleSearch) { appleSearch?.let { search -> snapshotFlow { search.shown }.collect { onSearch(it) } } }
    CompositionLocalProvider(LocalAppleSearch provides appleSearch) { SearchRoot(modifier = Modifier.fillMaxSize()) }
}

/**
 * A UIKit view controller for a page only the iPad's menu has: Inbox or Together.
 *
 * @param openRouteKey pushes a screen onto the page's stack, given its route key.
 * @param goBack pops the top screen off that stack.
 * @return the view controller hosting [MenuPageRoot].
 */
fun MenuPageViewController(
    page: MenuPage,
    openRouteKey: (String) -> Unit,
    goBack: () -> Unit,
    appleBar: AppleBar,
    onBar: (AppleBarShown) -> Unit,
): UIViewController = hostedPlace(PhoneNavigator(openRouteKey, goBack), appleBar, onBar) { MenuPageRoot(page, hasMenu = true) }

/**
 * The reader's paper in the parts SwiftUI paints with.
 *
 * @property red from 0 to 1, as [green] and [blue] are.
 * @property isDark true when the clock and Back have to be light.
 */
class BarPaper private constructor(val red: Double, val green: Double, val blue: Double, val isDark: Boolean) {
    internal companion object {
        fun of(strip: ClockStrip): BarPaper = with(strip.colour) {
            BarPaper(red.toDouble(), green.toDouble(), blue.toDouble(), strip.isDark)
        }
    }
}

/**
 * What SwiftUI draws in the bar over a page (S1-E16-56).
 *
 * @property title the page's name, or null for none.
 * @property buttons its buttons, in their order.
 */
data class AppleBarShown(val title: AppleBarTitle?, val buttons: List<AppleBarButton>)

/** Hands the page's bar to Swift now and each time it changes. */
@Composable
private fun TellsAppleBar(bar: AppleBar, onBar: (AppleBarShown) -> Unit) =
    LaunchedEffect(bar) { snapshotFlow { AppleBarShown(bar.title, bar.buttons) }.collect { onBar(it) } }

/**
 * Where the fonts of Apple's bar and menu lie in the app: the letters of the headings, the buttons and
 * the wordmark (Funnel Display is only for that). Swift makes
 * them known to iOS once, because Compose keeps its fonts to itself.
 */
@OptIn(ExperimentalResourceApi::class)
fun barFontAddresses(): List<String> =
    listOf("literata_semibold", "inter_semibold", "inter_regular", "funnel_display_bold").map { Res.getUri("font/$it.ttf") }

/**
 * A UIKit view controller for a screen pushed onto a stack (a story, a chapter, a writer...).
 *
 * @param routeKey the screen's [AppRoute.key], as Swift keeps it in the stack's path.
 * @param openRouteKey pushes a further screen onto the same stack.
 * @param goBack pops the top screen off the same stack.
 * @param onWholeScreen hears true while the screen takes the whole phone for a while, such as a new
 *   series, so SwiftUI hides the tab bar; false when that ends.
 * @param onClockStrip hears the reader's own paper, for Apple's bar and behind the clock; null when it ends.
 * @param appleBar what this page puts into Apple's bar; Swift keeps it and hands it back each press.
 * @param onBar hears the page's title and buttons now and each time they change.
 * @return the view controller hosting [RouteScreen]; for a key no route understands (which only a
 *   bug can cause, because Swift drops unknown saved keys first) it shows an empty page instead of
 *   stopping the app.
 */
fun RouteViewController(
    routeKey: String,
    openRouteKey: (String) -> Unit,
    goBack: () -> Unit,
    onWholeScreen: (Boolean) -> Unit,
    onClockStrip: (BarPaper?) -> Unit,
    appleBar: AppleBar,
    onBar: (AppleBarShown) -> Unit,
): UIViewController {
    // Step 1: turn the key back into a route.
    val route = AppRoute.fromKey(routeKey)

    // Step 2: draw it; an unknown key draws nothing rather than crashing.
    return hostedScreen(PhoneNavigator(openRouteKey, goBack), route) {
        CompositionLocalProvider(
            LocalWholeScreen provides { _, takesIt -> onWholeScreen(takesIt) },
            LocalClockStrip provides { strip, takesIt -> onClockStrip(if (takesIt) BarPaper.of(strip) else null) },
            LocalAppleBar provides appleBar,
        ) {
            TellsAppleBar(appleBar, onBar)
            if (route != null) RouteScreen(route = route, modifier = Modifier.fillMaxSize())
        }
    }
}

/**
 * iOS opened the app with one of its own addresses, after the age check on the website.
 *
 * @param address the whole address; only which page it names is read, never what it says.
 */
fun openedWithAddress(address: String) = returnedFromAddress(address)
