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
 * Swift, which pushes it onto the tab's NavigationStack. Search sits apart from the four tabs, at the
 * bar's trailing end, as on the native design canvas (Robert, 4 Dec 2026).
 */
package tech.ghemotoc.ui.navigation

import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import androidx.compose.ui.window.ComposeUIViewController
import kotlinx.coroutines.MainScope
import platform.UIKit.UIViewController
import tech.ghemotoc.ui.continuing.ContinueReadingKeeper
import tech.ghemotoc.ui.continuing.StripScreen
import tech.ghemotoc.ui.continuing.WithContinueStrip
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.data.backendForScreens
import tech.ghemotoc.ui.platform.returnedFromAddress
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
 * Says whether a pushed screen takes the whole phone, so SwiftUI hides the tab bar under it.
 *
 * @param routeKey the screen's [AppRoute.key].
 * @return true for the reader.
 */
fun isFullScreenRouteKey(routeKey: String): Boolean = AppRoute.fromKey(routeKey)?.isFullScreen == true

/**
 * The iPhone's [AppNavigator]: it passes each request to the Swift navigation stack it belongs to.
 *
 * @param openRouteKey pushes the screen for a route key onto this stack (Swift).
 * @param goBack pops the top screen off this stack (Swift).
 */
private class PhoneNavigator(
    private val openRouteKey: (String) -> Unit,
    private val goBack: () -> Unit,
) : AppNavigator {
    /** Hands the route's key to Swift, which pushes the screen with Apple's own animation. */
    override fun open(route: AppRoute) = openRouteKey(route.key)

    /** Asks Swift to go back one screen, as the back swipe does. */
    override fun back() = goBack()
}

/**
 * The Continue reading strip's story, one for every tab, so a newly pushed screen has it at once.
 * Made on first use, after connectPhoneBackend() ran at launch, and kept for the app's life.
 */
private val continueReading: ContinueReadingKeeper by lazy { ContinueReadingKeeper(MainScope(), backendForScreens) }

/**
 * Hosts one shared screen with what every hosted screen needs: the theme and the navigator.
 * Each hosted screen is its own Compose tree, so each needs both around it.
 *
 * @param navigator the stack this screen belongs to.
 * @param place the screen as the Continue reading strip sees it; null leaves the strip out.
 * @param screen the screen itself.
 * @return a UIKit view controller for SwiftUI to place.
 */
private fun hostedScreen(navigator: AppNavigator, place: StripScreen?, screen: @Composable () -> Unit): UIViewController =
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
            ) {
                // Step 3: the Continue reading strip under it, above Apple's tab bar (APPS-HUB-9).
                if (place == null) screen() else WithContinueStrip(place, continueReading, navigator, screen)
            }
        }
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
): UIViewController = hostedScreen(PhoneNavigator(openRouteKey, goBack), StripScreen.Tab(destination)) {
    TabRoot(destination = destination, modifier = Modifier.fillMaxSize())
}

/**
 * A UIKit view controller that shows the Search screen, opened from the tab bar's Search button.
 *
 * @param openRouteKey pushes a screen onto Search's stack, given its route key.
 * @param goBack pops the top screen off Search's stack.
 * @return the view controller hosting [SearchRoot].
 */
fun SearchRootViewController(
    openRouteKey: (String) -> Unit,
    goBack: () -> Unit,
): UIViewController = hostedScreen(PhoneNavigator(openRouteKey, goBack), StripScreen.SearchTab) {
    SearchRoot(modifier = Modifier.fillMaxSize())
}

/**
 * A UIKit view controller for a screen pushed onto a stack (a story, a chapter, a writer...).
 *
 * @param routeKey the screen's [AppRoute.key], as Swift keeps it in the stack's path.
 * @param openRouteKey pushes a further screen onto the same stack.
 * @param goBack pops the top screen off the same stack.
 * @param onWholeScreen hears true while the screen takes the whole phone for a while, such as a new
 *   series, so SwiftUI hides the tab bar; false when that ends.
 * @return the view controller hosting [RouteScreen]; for a key no route understands (which only a
 *   bug can cause, because Swift drops unknown saved keys first) it shows an empty page instead of
 *   stopping the app.
 */
fun RouteViewController(
    routeKey: String,
    openRouteKey: (String) -> Unit,
    goBack: () -> Unit,
    onWholeScreen: (Boolean) -> Unit,
): UIViewController {
    // Step 1: turn the key back into a route.
    val route = AppRoute.fromKey(routeKey)

    // Step 2: draw it; an unknown key draws nothing rather than crashing.
    return hostedScreen(PhoneNavigator(openRouteKey, goBack), route?.let(StripScreen::Pushed)) {
        CompositionLocalProvider(LocalWholeScreen provides { _, takesIt -> onWholeScreen(takesIt) }) {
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
