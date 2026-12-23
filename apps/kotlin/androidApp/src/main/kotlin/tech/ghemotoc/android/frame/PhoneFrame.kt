/*
 * The Android phone frame: the Material 3 bottom bar, one back stack per tab, predictive back
 * and edge-to-edge drawing (APPS-ANDROID-1; Android design canvas, 4 Dec 2026).
 * Who calls it: MainActivity.
 * What it calls next: TabRoot() and RouteScreen() in :shared:ui, which draw each
 * screen, with LocalAppNavigator set to this frame's back stack (NavHostAppNavigator).
 *
 * How it behaves (Material 3 and the canvas):
 *   - Four tabs: Home, Library, Write, Profile (TopLevelDestination). At the bottom on a phone; in
 *     a menu at the side on a tablet or an open foldable, by the window's size (APPS-HUB-7).
 *   - Each tab keeps its own history: leaving a tab and coming back shows the screen left open.
 *   - Tapping the open tab goes back to its first screen.
 *   - A screen a shared screen opens (story, chapter, writer, settings) joins the open tab's history.
 *   - Back inside a tab goes back one screen; back on another tab's first screen goes to Home;
 *     back on Home leaves the app. The back swipe previews the screen underneath (predictive
 *     back, switched on in AndroidManifest.xml; the navigation library draws the preview).
 *   - The Continue reading strip stands above the bottom bar, or at the foot of the page beside the
 *     side menu, wherever showsContinueStrip() says so (APPS-HUB-9).
 *   - The app draws behind the status and navigation bars; the bar and every screen keep their
 *     content inside the safe area (camera cut-out included), never under it (Robert, 16 Dec 2026).
 *   - The status bar and the button bar are the lilac bar colour on every screen (SystemBarBackdrop).
 */
package tech.ghemotoc.android.frame

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.NavigationRail
import androidx.compose.material3.NavigationRailItem
import androidx.compose.material3.NavigationRailItemDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.lifecycle.viewmodel.compose.viewModel
import androidx.navigation.NavGraph.Companion.findStartDestination
import androidx.navigation.NavGraphBuilder
import androidx.navigation.NavHostController
import androidx.navigation.NavType
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.navigation
import androidx.navigation.compose.rememberNavController
import androidx.navigation.navArgument
import tech.ghemotoc.ui.components.hasSideMenu
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.continuing.ContinueStrip
import tech.ghemotoc.ui.continuing.FollowReading
import tech.ghemotoc.ui.continuing.StripScreen
import tech.ghemotoc.ui.continuing.stripStoryFor
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.home.ContinueReadingAnswer
import tech.ghemotoc.ui.navigation.AppNavigator
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.RouteScreen
import tech.ghemotoc.ui.navigation.TabRoot
import tech.ghemotoc.ui.navigation.TopLevelDestination
import tech.ghemotoc.ui.theme.GhemotocNightColors
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The gap at the end and the foot of the page's panel beside the side menu (the tablet boards). */
private val PanelGap = 16.dp

/** The widest the Continue strip grows in the panel. */
private val StripWidth = 480.dp

/** The room above the first tab in the side menu. */
private val MenuTop = 16.dp

/**
 * The whole Android app: the tabs plus the screen of the open one.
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

    val routeKey = backStackEntry?.arguments?.getString(ROUTE_KEY_ARGUMENT)
    val showsTabs = showsBottomBar(screenRoute, routeKey)
    val showsSideMenu = showsTabs && hasSideMenu(windowSize())
    val onTabTapped: (TopLevelDestination) -> Unit = { tapped -> navController.openTab(tapped, openTab) }

    // The Continue reading strip: above the bar on a phone, at the foot of the panel on a tablet.
    val stripStory = stripStoryOn(stripScreenFor(openTab, routeKey))

    // Step 2: lay out the bar and the screen. safeDrawing keeps content clear of the status bar,
    // the navigation bar and the camera cut-out in every orientation; SystemBarBackdrop paints
    // the system bars themselves in the lilac bar colour (APPS-ANDROID-3).
    SystemBarBackdrop {
        Scaffold(
            contentWindowInsets = WindowInsets.safeDrawing,
            // Beside the side menu the page is a panel on the bars' lilac.
            containerColor = if (showsSideMenu) MaterialTheme.colorScheme.surfaceContainer else MaterialTheme.colorScheme.background,
            bottomBar = {
                Column {
                    if (showsTabs && !showsSideMenu) {
                        if (stripStory != null) ContinueStrip(stripStory, appNavigator)
                        PhoneBottomBar(openTab, onTabTapped)
                    }
                }
            },
        ) { innerPadding ->
            // Step 3: the screens, with the space the bars leave and those insets marked as used.
            // Shared screens open others through LocalAppNavigator, never through Android directly.
            CompositionLocalProvider(LocalAppNavigator provides appNavigator) {
                Row(Modifier.padding(innerPadding).consumeWindowInsets(innerPadding)) {
                    if (showsSideMenu) SideMenu(openTab, onTabTapped)
                    Column(Modifier.weight(1f).fillMaxHeight().panel(showsSideMenu)) {
                        // Always at this place in the tree, so opening a foldable keeps every screen.
                        TabScreens(navController, Modifier.weight(1f))
                        if (showsSideMenu && stripStory != null) PanelStrip(stripStory, appNavigator)
                    }
                }
            }
        }
    }
}

/** Every tab with its own back stack; the one on top is drawn. */
@Composable
private fun TabScreens(navController: NavHostController, modifier: Modifier) {
    NavHost(navController = navController, startDestination = TopLevelDestination.start.route, modifier = modifier) {
        TopLevelDestination.entries.forEach { destination -> tabGraph(destination) }
    }
}

/**
 * The Material 3 bottom bar with one item per tab. Each item has a written label, which TalkBack
 * reads with its "selected" state. The open tab's label takes the page's text colour: Material's
 * own choice, the violet of a selected chip at night, is too dark to read on the bar.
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
                label = { TabName(destination) },
                colors = NavigationBarItemDefaults.colors(
                    selectedIconColor = openTabIcon(),
                    selectedTextColor = MaterialTheme.colorScheme.onSurface,
                    indicatorColor = openTabMark(),
                ),
            )
        }
    }
}

/**
 * A tab's name on one line, as Material 3 asks: with very large text a long name ("Bibliotecă")
 * ends in "…" instead of pushing the bar taller. TalkBack still reads the whole name, because the
 * item takes its accessible name from the full text.
 */
@Composable
private fun TabName(destination: TopLevelDestination) =
    Text(tabLabel(destination), fontWeight = FontWeight.SemiBold, maxLines = 1, overflow = TextOverflow.Ellipsis)

/**
 * The colour behind the open tab's icon: pink by day, violet at night (the boards' tab bar).
 * Material's own choice is the lilac of the bar itself, which marks nothing.
 */
@Composable
private fun openTabMark(): Color {
    val colors = GhemotocTokens.colors
    return if (colors === GhemotocNightColors) colors.chipOn else colors.cardPink
}

/** The open tab's icon, readable on [openTabMark]. */
@Composable
private fun openTabIcon(): Color {
    val colors = GhemotocTokens.colors
    return if (colors === GhemotocNightColors) colors.chipOnText else colors.heading
}

/** The story the strip offers on the open screen, or null when it stays away. */
@Composable
private fun stripStoryOn(screen: StripScreen?): ContinueReadingAnswer? {
    val backend = LocalGhemotocBackend.current
    val keeper = viewModel { ContinueReadingViewModel(backend) }.keeper
    FollowReading(screen, keeper)
    return stripStoryFor(screen, keeper)
}

/** The strip as a card at the end of the panel's foot, under the column that lists things (the tablet boards). */
@Composable
private fun PanelStrip(reading: ContinueReadingAnswer, navigator: AppNavigator) {
    Box(Modifier.fillMaxWidth().background(MaterialTheme.colorScheme.background).padding(16.dp), Alignment.CenterEnd) {
        ContinueStrip(reading, navigator, Modifier.widthIn(max = StripWidth).clip(RoundedCornerShape(GhemotocRadii.field)))
    }
}

/** The page's rounded panel beside the side menu; on a phone the page fills the screen. */
private fun Modifier.panel(isBesideMenu: Boolean): Modifier =
    if (isBesideMenu) padding(end = PanelGap, bottom = PanelGap).clip(RoundedCornerShape(GhemotocRadii.dialog)) else this

/**
 * The same tabs in Material 3's navigation rail, for a tablet or an open foldable. It scrolls when
 * large text makes the items taller than the window.
 *
 * @param openTab the tab shown as selected, or null on a screen outside the tabs.
 * @param onTabTapped called with the tab the member tapped.
 */
@Composable
private fun SideMenu(openTab: TopLevelDestination?, onTabTapped: (TopLevelDestination) -> Unit) {
    // The Scaffold has already kept everything clear of the system bars.
    NavigationRail(
        modifier = Modifier.fillMaxHeight().verticalScroll(rememberScrollState()).padding(top = MenuTop),
        containerColor = MaterialTheme.colorScheme.surfaceContainer,
        windowInsets = WindowInsets(0, 0, 0, 0),
    ) {
        TopLevelDestination.entries.forEach { destination ->
            NavigationRailItem(
                selected = destination == openTab,
                onClick = { onTabTapped(destination) },
                icon = { TabIcon(destination) },
                label = { TabName(destination) },
                colors = NavigationRailItemDefaults.colors(
                    selectedIconColor = openTabIcon(),
                    selectedTextColor = MaterialTheme.colorScheme.onSurface,
                    indicatorColor = openTabMark(),
                ),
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
