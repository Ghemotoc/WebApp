/*
 * The bridge between the iPhone's SwiftUI tab bar and the shared tab screens (APPS-IOS-1, APPS Apple).
 * Who calls it: RootTabView.swift in iosApp, through the SharedUi framework (Swift sees these
 * functions as PhoneShellBridgeKt.<name>).
 * What it calls next: TopLevelDestination for the list of tabs, GhemotocTheme for the new look's
 * colours and type (APPS-2c), and TabRoot() / SearchRoot() in commonMain for what each tab shows.
 *
 * Why the tab bar is SwiftUI and not Compose: Robert wants Apple's own tab bar and navigation
 * (Liquid Glass) on iPhone (ADR 0017; 1 Dec 2026). So SwiftUI draws the bar and each tab hosts one
 * Compose screen made here. Search sits apart from the four tabs, at the bar's trailing end, as on
 * the native design canvas (Robert, 4 Dec 2026).
 */
package tech.ghemotoc.ui.navigation

import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.ui.Modifier
import androidx.compose.ui.window.ComposeUIViewController
import platform.UIKit.UIViewController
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
 * Checks a route the phone saved earlier (for example before an update) against today's tabs.
 *
 * @param route the saved route, or null when nothing was saved.
 * @return true when a tab with that route still exists.
 */
fun isKnownTabRoute(route: String?): Boolean = TopLevelDestination.fromRoute(route) != null

/**
 * A UIKit view controller that shows the root screen of one tab.
 * SwiftUI makes one per tab and keeps it, so each tab keeps its scroll position and state.
 *
 * @param destination which tab.
 * @return the view controller hosting [TabRoot] for that tab, inside [GhemotocTheme].
 */
fun TabRootViewController(destination: TopLevelDestination): UIViewController =
    ComposeUIViewController {
        // Each hosted screen is its own Compose tree, so each one needs the theme around it
        // (day or night follows the phone, as GhemotocTheme decides).
        GhemotocTheme { TabRoot(destination = destination, modifier = Modifier.fillMaxSize()) }
    }

/**
 * A UIKit view controller that shows the Search screen, opened from the tab bar's Search button.
 *
 * @return the view controller hosting [SearchRoot], inside [GhemotocTheme].
 */
fun SearchRootViewController(): UIViewController =
    ComposeUIViewController {
        GhemotocTheme { SearchRoot(modifier = Modifier.fillMaxSize()) }
    }
