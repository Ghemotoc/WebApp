/*
 * The Android frame: the pages of the app, each with its own back stack, beside a menu on a tablet
 * and over the tabs on a phone (APPS-ANDROID-1; APPS-HUB-7; S1-E16-18g, board A01).
 * Who calls it: MainActivity.
 * What it calls next: PhoneBottomBar or SideMenuBar; ScreenOrSides, then MenuPageRoot() and RouteScreen() in :shared:ui,
 * which draw each screen, with LocalAppNavigator set to this frame's back stack (NavHostAppNavigator).
 *
 * How it behaves (Material 3 and the canvas):
 *   - A phone has four tabs at the foot: Home, Library, Write, Profile (TopLevelDestination), shown as
 *     icons. Pulling past a page's end brings their words (S1-E16-60).
 *   - A tablet or an open foldable has a menu at the left, by the window's size. From 1000 dp it stands
 *     open until the person closes it, and the app remembers that (Robert, 23 Dec 2026); closed, and on
 *     a narrower window, it is a rail with the same pages.
 *   - Each page keeps its own history: leaving it and coming back shows the screen left open.
 *   - Tapping the open page goes back to its first screen.
 *   - When a member logs out, every page closes, so the next person finds none of them (S1-E16-92).
 *   - A screen a shared screen opens (story, chapter, writer, settings) joins the open page's history.
 *   - Back inside a page goes back one screen; back on another page's first screen goes to Home;
 *     back on Home leaves the app. The back swipe previews the screen underneath (predictive
 *     back, switched on in AndroidManifest.xml; the navigation library draws the preview).
 *   - A foldable phone held half open like a book shows a list and its open page side by side (BookPosture.kt).
 *   - The app draws behind the status and navigation bars; the bar and every screen keep their
 *     content inside the safe area (camera cut-out included), never under it (Robert, 16 Dec 2026).
 *   - The status bar and the button bar have the page's color on every screen (SystemBarBackdrop);
 *     the reader has its own paper there.
 */
package tech.ghemotoc.android.frame

import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.isImeVisible
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.material3.Scaffold
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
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
import tech.ghemotoc.android.notifying.OpenPressedNotification
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.components.Fold
import tech.ghemotoc.ui.components.hasSideMenu
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.continuing.LocalContinueReading
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.menu.LocalMenuShelves
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.ClockStrip
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.LocalClockStrip
import tech.ghemotoc.ui.navigation.LocalSideMenu
import tech.ghemotoc.ui.navigation.LocalWholeScreen
import tech.ghemotoc.ui.navigation.MenuPage
import tech.ghemotoc.ui.navigation.SideMenu
import tech.ghemotoc.ui.navigation.TabWords
import tech.ghemotoc.ui.navigation.showsTabWords
import tech.ghemotoc.ui.platform.PagesOwner
import tech.ghemotoc.ui.platform.rememberDeviceNotes

/**
 * The whole Android app: the menu or the tabs, and the open screen.
 *
 * @param navController the back stack; tests and previews may pass their own.
 * @param fold where the phone folds while it is half open like a book, or null; tests may pass their own.
 */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun PhoneFrame(navController: NavHostController = rememberNavController(), fold: Fold? = currentFold()) {
    // Step 1: read the screen on top of the back stack, so the menu knows which page is open.
    val backStackEntry by navController.currentBackStackEntryAsState()
    val screenRoute = backStackEntry?.destination?.route
    val openPage = pageForScreen(screenRoute)
    val appNavigator = remember(navController) { NavHostAppNavigator(navController) }
    val routeKey = backStackEntry?.arguments?.getString(ROUTE_KEY_ARGUMENT)
    // The screen that hides a phone's bar for a while, such as a new series. Leaving it shows the bar at once.
    var wholeScreenKey by remember { mutableStateOf<String?>(null) }
    val onWholeScreen = remember<(AppRoute, Boolean) -> Unit> {
        { route, takesIt -> if (takesIt) wholeScreenKey = route.key else if (wholeScreenKey == route.key) wholeScreenKey = null }
    }
    // The reader's paper behind the system bars. Of two pages that change places, only the one in sight clears its own.
    var clockStrip by remember { mutableStateOf<ClockStrip?>(null) }
    val onClockStrip = remember<(ClockStrip, Boolean) -> Unit> {
        { strip, takesIt -> if (takesIt) clockStrip = strip else if (clockStrip === strip) clockStrip = null }
    }
    ClosePagesWithTheirOwner(navController)
    val onPageTapped: (MenuPage) -> Unit = { tapped -> navController.openPage(tapped, openPage) }

    // Step 2: the reader takes the whole screen; most other screens have the menu or the tabs.
    val memory = rememberSideMenuMemory()
    val isPhone = !hasSideMenu(windowSize())
    val menu = if (showsSideMenu(screenRoute, routeKey)) sideMenuFor(windowSize(), memory.isClosed) else SideMenu.None
    val route = routeKey?.let(AppRoute::fromKey)
    val continueReading = rememberContinueReading(route)
    val isVisitor = isVisitor()
    val menuShelves = rememberMenuShelves(isPhone, openPage)
    val menuState = rememberSideMenuState(continueReading, isVisitor, menuShelves, route)

    // A phone's tabs show icons; their words come when the finger pulls past the page's end (S1-E16-60).
    val tabWords = remember { TabWords() }
    LaunchedEffect(screenRoute, routeKey) { tabWords.hide() }

    // Step 3: lay out the bar and the screen. safeDrawing keeps content clear of the status bar,
    // the navigation bar and the camera cut-out in every orientation; SystemBarBackdrop paints
    // the system bars themselves in the page's color (APPS-ANDROID-3).
    SystemBarBackdrop(clockStrip) {
        Scaffold(
            contentWindowInsets = WindowInsets.safeDrawing,
            bottomBar = {
                if (isPhone && showsBottomBar(screenRoute, routeKey, wholeScreenKey, WindowInsets.isImeVisible)) {
                    PhoneBottomBar(barTabFor(openPage), isVisitor, tabWords) { onPageTapped(MenuPage.of(it)) }
                }
            },
        ) { innerPadding ->
            // Step 4: the screens, with the space the bars leave and those insets marked as used.
            // Shared screens open others through LocalAppNavigator, never through Android directly.
            CompositionLocalProvider(
                LocalAppNavigator provides appNavigator,
                LocalSideMenu provides menu,
                LocalContinueReading provides continueReading,
                LocalWholeScreen provides onWholeScreen,
                LocalClockStrip provides onClockStrip,
                LocalFold provides fold,
                LocalMenuShelves provides menuShelves,
            ) {
                OpenPressedNotification(appNavigator)
                PutOpenPageBesideItsList(navController, backStackEntry)
                Row(Modifier.padding(innerPadding).consumeWindowInsets(innerPadding)) {
                    if (menu != SideMenu.None) {
                        SideMenuBar(
                            menu,
                            menuMarkFor(openPage, route),
                            menuState,
                            memory,
                            MenuActions(
                                onPageTapped,
                                openSettings = { if (route != AppRoute.Settings) appNavigator.open(AppRoute.Settings) },
                                openShelf = { id -> if (route != AppRoute.Shelf(id)) navController.openShelf(id, openPage) },
                            ),
                        )
                    }
                    // Always at this place in the tree, so closing the menu or turning the tablet keeps every screen.
                    PageScreens(navController, Modifier.weight(1f).fillMaxHeight().then(if (isPhone) Modifier.showsTabWords(tabWords) else Modifier))
                }
            }
        }
    }
}

/** Every page with its own back stack; the one on top is drawn. */
@Composable
private fun PageScreens(navController: NavHostController, modifier: Modifier) {
    NavHost(navController = navController, startDestination = MenuPage.start.route, modifier = modifier) {
        MenuPage.entries.forEach { page -> pageGraph(page) }
    }
}

/**
 * Adds one page's own graph: its first screen and the screens opened on top of it.
 *
 * @param page the page whose graph to add.
 */
private fun NavGraphBuilder.pageGraph(page: MenuPage) {
    navigation(startDestination = page.rootRoute, route = page.route) {
        composable(page.rootRoute) { entry -> ScreenOrSides(entry, page, route = null) }
        pushedScreens(page)
    }
}

/**
 * Adds the shared screens that open on top of one tab (APPS-ANDROID-2). The screen's AppRoute is
 * rebuilt from the key in its route, so it survives the app being closed in the background.
 *
 * @param page the page whose history the screens join.
 */
private fun NavGraphBuilder.pushedScreens(page: MenuPage) {
    val keyArgument = navArgument(ROUTE_KEY_ARGUMENT) { type = NavType.StringType }
    composable(page.pushedScreenPattern, arguments = listOf(keyArgument)) { entry ->
        // Step 1: read the key back; the navigation library has already decoded it.
        val key = entry.arguments?.getString(ROUTE_KEY_ARGUMENT).orEmpty()

        // Step 2: an unknown key (from an older version of the app) shows the tab's first screen.
        ScreenOrSides(entry, page, AppRoute.fromKey(key))
    }
}

/**
 * Opens a page after a tap on the bar or the menu (see [tabTapFor] for the rule).
 *
 * @param tapped the page the member tapped.
 * @param current the page open now, or null.
 */
private fun NavHostController.openPage(tapped: MenuPage, current: MenuPage?) {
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

/** Opens a shelf from the menu on top of the Library's first screen, so Back leads to the Library. */
private fun NavHostController.openShelf(id: String, current: MenuPage?) {
    if (current != MenuPage.Library) openPage(MenuPage.Library, current)
    popBackStack(route = MenuPage.Library.rootRoute, inclusive = false)
    navigate(pushedScreenRoute(MenuPage.Library, AppRoute.Shelf(id)))
}

/** Closes every page when the member they belong to has left (S1-E16-92). */
@Composable
private fun ClosePagesWithTheirOwner(navController: NavHostController) {
    val session = LocalGhemotocBackend.current.session
    val notes = rememberDeviceNotes()
    val owner = remember(session, notes) { PagesOwner(session, notes) }
    LaunchedEffect(owner, navController) { owner.leaves.collect { navController.closeEveryPage() } }
}

/**
 * Takes every screen of every page away, with what was typed there, and opens the same tab at its start.
 * The Inbox and Together, which only a member's menu has, give way to Home.
 */
private fun NavHostController.closeEveryPage() {
    val open = pageForScreen(currentBackStackEntry?.destination?.route)
    // Step 1: the pages in the open history, Home's first screen too.
    openHomeAnew()
    // Step 2: the pages left earlier, which Android keeps to bring back. To forget them it puts them on top of
    // Home for a moment and can take Home away with them, so Home opens anew once more.
    MenuPage.entries.forEach { page -> clearBackStack(page.route) }
    openHomeAnew()
    // Step 3: the tab the person was on, opened as by a tap. Profile now says "Log in".
    val tab = open?.tab?.let(MenuPage::of) ?: MenuPage.start
    if (tab != MenuPage.start) openPage(tab, current = MenuPage.start)
}

/** Home's first screen, made anew, with nothing under it. */
private fun NavHostController.openHomeAnew() = navigate(MenuPage.start.route) { popUpTo(graph.id) { inclusive = true } }

/** True once the app knows that nobody is signed in. */
@Composable
private fun isVisitor(): Boolean {
    val signInState by LocalGhemotocBackend.current.session.signInState.collectAsStateWithLifecycle(SignInState.Checking)
    return signInState == SignInState.SignedOut
}
