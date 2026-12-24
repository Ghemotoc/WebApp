/*
 * The Android frame's routing rules, kept free of Compose so plain JVM tests can check them
 * (APPS-ANDROID-1).
 * Who calls it: PhoneFrame (the bottom bar and the back stack) and TabRoutesTest.
 * What it calls next: TopLevelDestination in :shared:ui, the tab list both phone frames share.
 *
 * How the back stack is laid out: each tab is its own nested graph named by the tab's route
 * ("home"), whose first screen is "<tab>/root" ("home/root"). Area builders add more screens
 * inside a tab as "<tab>/<screen>" ("library/shelf"). A shared screen opened with AppNavigator
 * (a story, a chapter, a writer) is "<tab>/screen/<encoded AppRoute key>", pushed on the open
 * tab's own history (APPS-ANDROID-2). Search is one of those: Home's
 * search button opens it (APPS-HUB-5). A screen outside every tab would have a route with no tab
 * prefix and show without the bottom bar.
 */
package tech.ghemotoc.android.frame

import java.net.URLEncoder
import tech.ghemotoc.ui.continuing.StripScreen
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination

/** The route of a tab's first screen, for example "home/root". */
val TopLevelDestination.rootRoute: String
    get() = "$route/root"

/**
 * Finds the tab a screen belongs to, from the screen's route.
 *
 * @param screenRoute the route of the screen on top of the back stack, or null before the first
 *   screen is shown.
 * @return the tab whose graph holds the screen, or null for a screen outside the tabs.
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
 * hides on screens outside them and on the reader, which takes the whole phone as on the
 * Android design canvas (board B02).
 *
 * @param screenRoute the route of the screen on top of the back stack.
 * @param routeKey the [AppRoute.key] of a pushed screen, or null for any other screen.
 * @param wholeScreenKey the key of a screen that takes the whole phone for a while (TakesWholeScreen), or null.
 * @return true when the bar shows.
 */
fun showsBottomBar(screenRoute: String?, routeKey: String? = null, wholeScreenKey: String? = null): Boolean {
    val pushedScreen = routeKey?.let(AppRoute::fromKey)
    val takesWholeScreen = pushedScreen != null && (pushedScreen.isFullScreen || routeKey == wholeScreenKey)
    return tabForScreen(screenRoute) != null && !takesWholeScreen
}

/**
 * The open screen as the Continue reading strip sees it (APPS-HUB-9).
 *
 * @param openTab the tab the screen belongs to, or null outside the tabs.
 * @param routeKey the [AppRoute.key] of a pushed screen, or null for a tab's first screen.
 * @return null when no tab is open. An unknown key shows the tab's first screen, so it counts as that.
 */
fun stripScreenFor(openTab: TopLevelDestination?, routeKey: String?): StripScreen? {
    val route = routeKey?.let(AppRoute::fromKey)
    return if (openTab != null && route != null) StripScreen.Pushed(route) else openTab?.let(StripScreen::Tab)
}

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

/** The name of the argument that carries an [AppRoute.key] in a pushed screen's route. */
const val ROUTE_KEY_ARGUMENT: String = "key"

/** The route pattern of the shared screens pushed inside a tab, for example "home/screen/{key}". */
val TopLevelDestination.pushedScreenPattern: String
    get() = "$route/screen/{$ROUTE_KEY_ARGUMENT}"

/**
 * The concrete route that opens a shared screen inside a tab.
 *
 * @param tab the tab whose history the screen joins.
 * @param appRoute the screen to open.
 * @return for example "library/screen/story%2F123"; the key is URL-encoded so its "/" stays one
 *   argument. The navigation library decodes it before the screen reads it.
 */
fun pushedScreenRoute(tab: TopLevelDestination, appRoute: AppRoute): String {
    val encodedKey = URLEncoder.encode(appRoute.key, "UTF-8") // the String overload: the Charset one needs Android 13
    return "${tab.route}/screen/$encodedKey"
}
