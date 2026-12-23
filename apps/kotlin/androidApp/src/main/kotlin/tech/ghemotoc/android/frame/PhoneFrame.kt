/*
 * The Android phone frame: the Material 3 bottom bar, one back stack per tab, predictive back
 * and edge-to-edge drawing (APPS-ANDROID-1; Android design canvas, 4 Dec 2026).
 * Who calls it: MainActivity.
 * What it calls next: TabRoot(), RouteScreen() and SearchRoot() in :shared:ui, which draw each
 * screen, with LocalAppNavigator set to this frame's back stack (NavHostAppNavigator).
 *
 * How it behaves (Material 3 and the canvas):
 *   - Four tabs at the bottom: Home, Library, Write, Profile (TopLevelDestination).
 *   - Each tab keeps its own history: leaving a tab and coming back shows the screen left open.
 *   - Tapping the open tab goes back to its first screen.
 *   - A screen a shared screen opens (story, chapter, writer, settings) joins the open tab's history.
 *   - Back inside a tab goes back one screen; back on another tab's first screen goes to Home;
 *     back on Home leaves the app. The back swipe previews the screen underneath (predictive
 *     back, switched on in AndroidManifest.xml; the navigation library draws the preview).
 *   - The app draws behind the status and navigation bars; the bar and every screen keep their
 *     content inside the safe area (camera cut-out included), never under it (Robert, 16 Dec 2026).
 *   - The status bar and the button bar are the lilac bar colour on every screen (SystemBarBackdrop).
 */
package tech.ghemotoc.android.frame

import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.style.TextOverflow
import androidx.navigation.NavGraph.Companion.findStartDestination
import androidx.navigation.NavGraphBuilder
import androidx.navigation.NavHostController
import androidx.navigation.NavType
import androidx.navigation.navArgument
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.navigation
import androidx.navigation.compose.rememberNavController
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.RouteScreen
import tech.ghemotoc.ui.navigation.SearchRoot
import tech.ghemotoc.ui.navigation.TabRoot
import tech.ghemotoc.ui.navigation.TopLevelDestination

/**
 * The whole Android phone app: bottom bar plus the screen of the open tab.
 *
 * @param navController the back stack; tests and previews may pass their own.
 */
@Composable
fun PhoneFrame(navController: NavHostController = rememberNavController()) {
    // Step 1: read the screen on top of the back stack, so the bar knows which tab is open.
    val backStackEntry by navController.currentBackStackEntryAsState()
    val screenRoute = backStackEntry?.destination?.route
    val openTab = tabForScreen(screenRoute)
    val appNavigator = remember(navController) { NavHostAppNavigator(navController) }

    // Step 2: lay out the bar and the screen. safeDrawing keeps content clear of the status bar,
    // the navigation bar and the camera cut-out in every orientation; SystemBarBackdrop paints
    // the system bars themselves in the lilac bar colour (APPS-ANDROID-3).
    SystemBarBackdrop {
        Scaffold(
            contentWindowInsets = WindowInsets.safeDrawing,
            bottomBar = {
                if (showsBottomBar(screenRoute, backStackEntry?.arguments?.getString(ROUTE_KEY_ARGUMENT))) {
                    PhoneBottomBar(openTab = openTab, onTabTapped = { tapped -> navController.openTab(tapped, openTab) })
                }
            },
        ) { innerPadding ->
            // Step 3: the screens, with the space the bars leave and those insets marked as used.
            // Shared screens open others through LocalAppNavigator, never through Android directly.
            CompositionLocalProvider(LocalAppNavigator provides appNavigator) {
                NavHost(
                    navController = navController,
                    startDestination = TopLevelDestination.start.route,
                    modifier = Modifier.padding(innerPadding).consumeWindowInsets(innerPadding),
                ) {
                    TopLevelDestination.entries.forEach { destination -> tabGraph(destination) }
                    composable(SEARCH_ROUTE) { SearchRoot() }
                }
            }
        }
    }
}

/**
 * The Material 3 bottom bar with one item per tab. Each item has a written label, which TalkBack
 * reads with its "selected" state.
 *
 * The bar keeps its items clear of the system navigation bar and of the camera cut-out: turned
 * sideways, a phone's cut-out sits at the left or right edge, where Material's default insets
 * (system bars only) would let the first or last item slide under it (Robert, 16 Dec 2026:
 * nothing important under the cut-out in any orientation; skill review, 18 Dec 2026).
 *
 * @param openTab the tab shown as selected, or null on a screen outside the tabs.
 * @param onTabTapped called with the tab the member tapped.
 */
@Composable
private fun PhoneBottomBar(openTab: TopLevelDestination?, onTabTapped: (TopLevelDestination) -> Unit) {
    NavigationBar(windowInsets = WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal + WindowInsetsSides.Bottom)) {
        TopLevelDestination.entries.forEach { destination ->
            NavigationBarItem(
                selected = destination == openTab,
                onClick = { onTabTapped(destination) },
                icon = { TabIcon(destination) },
                // One line, as Material 3 asks: with very large text a long name ("Bibliotecă")
                // ends in "…" instead of pushing the bar taller. TalkBack still reads the whole
                // name, because the item takes its accessible name from the full text.
                label = { Text(tabLabel(destination), maxLines = 1, overflow = TextOverflow.Ellipsis) },
            )
        }
    }
}

/**
 * Adds one tab's own graph: its first screen now, and the area builders' screens later.
 *
 * @param destination the tab whose graph to add.
 */
private fun NavGraphBuilder.tabGraph(destination: TopLevelDestination) {
    navigation(startDestination = destination.rootRoute, route = destination.route) {
        composable(destination.rootRoute) { TabRoot(destination) }
        pushedScreens(destination)
    }
}

/**
 * Adds the shared screens that open on top of one tab (APPS-ANDROID-2). The screen's AppRoute is
 * rebuilt from the key in its route, so it survives the app being closed in the background.
 *
 * @param destination the tab whose history the screens join.
 */
private fun NavGraphBuilder.pushedScreens(destination: TopLevelDestination) {
    val keyArgument = navArgument(ROUTE_KEY_ARGUMENT) { type = NavType.StringType }
    composable(destination.pushedScreenPattern, arguments = listOf(keyArgument)) { entry ->
        // Step 1: read the key back; the navigation library has already decoded it.
        val key = entry.arguments?.getString(ROUTE_KEY_ARGUMENT).orEmpty()

        // Step 2: an unknown key (from an older version of the app) shows the tab's first screen.
        val appRoute = AppRoute.fromKey(key)
        if (appRoute == null) TabRoot(destination) else RouteScreen(appRoute)
    }
}

/**
 * Opens a tab after a tap on the bottom bar (see [tabTapFor] for the rule).
 *
 * @param tapped the tab the member tapped.
 * @param current the tab open now, or null.
 */
private fun NavHostController.openTab(tapped: TopLevelDestination, current: TopLevelDestination?) {
    when (tabTapFor(tapped, current)) {
        // The open tab again: back to its first screen.
        TabTap.BackToTabRoot -> popBackStack(route = tapped.rootRoute, inclusive = false)

        // Another tab: keep only the start tab underneath (so back returns to Home), save the
        // tab being left, and bring back the tapped tab's saved screens.
        TabTap.SwitchTab -> navigate(tapped.route) {
            popUpTo(graph.findStartDestination().id) { saveState = true }
            launchSingleTop = true
            restoreState = true
        }
    }
}
