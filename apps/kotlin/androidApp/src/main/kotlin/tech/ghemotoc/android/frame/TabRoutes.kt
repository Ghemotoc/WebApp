/*
 * The Android frame's routing rules, kept free of Compose so plain JVM tests can check them
 * (APPS-ANDROID-1).
 * Who calls it: PhoneFrame (the bottom bar and the back stack) and TabRoutesTest.
 * What it calls next: TopLevelDestination in :shared:ui, the tab list both phone frames share.
 *
 * How the back stack is laid out: each tab is its own nested graph named by the tab's route
 * ("home"), whose first screen is "<tab>/root" ("home/root"). Area builders add more screens
 * inside a tab as "<tab>/<screen>" ("library/shelf"). Screens outside every tab, such as Search,
 * have a route with no tab prefix and show without the bottom bar.
 */
package tech.ghemotoc.android.frame

import tech.ghemotoc.ui.navigation.TopLevelDestination

/** The route of Search, which sits apart from the four tabs (opened from Home's search button). */
const val SEARCH_ROUTE: String = "search"

/** The route of a tab's first screen, for example "home/root". */
val TopLevelDestination.rootRoute: String
    get() = "$route/root"

/**
 * Finds the tab a screen belongs to, from the screen's route.
 *
 * @param screenRoute the route of the screen on top of the back stack, or null before the first
 *   screen is shown.
 * @return the tab whose graph holds the screen, or null for a screen outside the tabs (Search).
 */
fun tabForScreen(screenRoute: String?): TopLevelDestination? {
    // Step 1: no screen yet, so no tab is selected.
    if (screenRoute == null) return null

    // Step 2: the part before the first "/" names the tab ("library/shelf" -> "library").
    val tabRoute = screenRoute.substringBefore('/')
    return TopLevelDestination.fromRoute(tabRoute)
}

/**
 * Says whether the bottom bar shows over a screen. It shows on every screen inside a tab and
 * hides on screens outside them (Search now; the reader and editor will be full-screen screens
 * outside the tabs too, as on the Android design canvas).
 *
 * @param screenRoute the route of the screen on top of the back stack.
 * @return true when the bar shows.
 */
fun showsBottomBar(screenRoute: String?): Boolean = tabForScreen(screenRoute) != null

/** What a tap on a bottom-bar tab does. */
enum class TabTap {
    /** Switch to another tab, bringing back where the member left it. */
    SwitchTab,

    /** The tab is already open: go back to its first screen (Material 3 behaviour). */
    BackToTabRoot,
}

/**
 * Decides what a tap on a tab does.
 *
 * @param tapped the tab the member tapped.
 * @param current the tab that is open now, or null when a screen outside the tabs is open.
 * @return [TabTap.BackToTabRoot] when [tapped] is already open, otherwise [TabTap.SwitchTab].
 */
fun tabTapFor(tapped: TopLevelDestination, current: TopLevelDestination?): TabTap =
    if (tapped == current) TabTap.BackToTabRoot else TabTap.SwitchTab
