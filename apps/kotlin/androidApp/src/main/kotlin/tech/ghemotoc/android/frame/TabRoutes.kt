/*
 * The Android frame's routing rules, kept free of Compose so plain JVM tests can check them
 * (APPS-ANDROID-1).
 * Who calls it: PhoneFrame (the bottom bar and the back stack) and TabRoutesTest.
 * What it calls next: MenuPage in :shared:ui, the list of pages both frames share.
 *
 * How the back stack is laid out: each page of the menu (the four tabs, and Search, Inbox and Together,
 * which only a tablet's menu opens this way) is its own nested graph named by the page's route
 * ("home"), whose first screen is "<tab>/root" ("home/root"). Area builders add more screens
 * inside a tab as "<tab>/<screen>" ("library/shelf"). A shared screen opened with AppNavigator
 * (a story, a chapter, a writer) is "<tab>/screen/<encoded AppRoute key>", pushed on the open
 * tab's own history (APPS-ANDROID-2). Search is one of those: Home's
 * search button opens it (APPS-HUB-5). A screen outside every tab would have a route with no tab
 * prefix and show without the bottom bar.
 */
package tech.ghemotoc.android.frame

import java.net.URLEncoder
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.MenuPage
import tech.ghemotoc.ui.navigation.TopLevelDestination

/** The route of a page's first screen, for example "home/root". */
val MenuPage.rootRoute: String
    get() = "$route/root"

/**
 * Finds the page a screen belongs to, from the screen's route.
 *
 * @param screenRoute the route of the screen on top of the back stack, or null before the first
 *   screen is shown.
 * @return the page whose graph holds the screen, or null for a screen outside them.
 */
fun pageForScreen(screenRoute: String?): MenuPage? =
    // The part before the first "/" names the page ("library/shelf" -> "library").
    MenuPage.fromRoute(screenRoute?.substringBefore('/'))

/**
 * Says whether the bottom bar shows over a screen. It shows on every screen inside a tab and
 * hides on screens outside them and on the reader, which takes the whole phone as on the
 * Android design canvas (board B02).
 *
 * @param screenRoute the route of the screen on top of the back stack.
 * @param routeKey the [AppRoute.key] of a pushed screen, or null for any other screen.
 * @param wholeScreenKey the key of a screen that takes the whole phone for a while (TakesWholeScreen), or null.
 * @param isTyping true while the keyboard is open: the bar would stand on top of it and take the room of
 *   the page (S1-E16-56).
 * @return true when the bar shows.
 */
fun showsBottomBar(
    screenRoute: String?,
    routeKey: String? = null,
    wholeScreenKey: String? = null,
    isTyping: Boolean = false,
): Boolean {
    val pushedScreen = routeKey?.let(AppRoute::fromKey)
    val takesWholeScreen = pushedScreen != null && (pushedScreen.isFullScreen || routeKey == wholeScreenKey)
    return pageForScreen(screenRoute) != null && !takesWholeScreen && !isTyping
}

/** The same for the menu beside a tablet's page: only a page to read and the ways in go without it. */
fun showsSideMenu(screenRoute: String?, routeKey: String? = null): Boolean {
    val pushedScreen = routeKey?.let(AppRoute::fromKey)
    return pageForScreen(screenRoute) != null && pushedScreen?.hidesSideMenu != true
}

/**
 * The tab that is marked in a phone's bar while [page] is open. Search, Inbox and Together belong to
 * Home there, because on a phone Home is the way to them.
 */
fun barTabFor(page: MenuPage?): TopLevelDestination? = page?.let { it.tab ?: TopLevelDestination.start }

/**
 * The page that is marked in a tablet's menu (Sasha, 23 Dec 2026). A chat, a thread or a search opened
 * from another page is marked under Inbox, Together or Search; any other screen under the page it was
 * opened from. Settings has its own place at the menu's foot and marks no page. Back still leads to where
 * the person came from.
 *
 * @param page the page whose history holds the screen.
 * @param route the screen on top of it, or null for the page's first screen.
 */
fun menuMarkFor(page: MenuPage?, route: AppRoute?): MenuPage? = when (route) {
    AppRoute.Search -> MenuPage.Search
    AppRoute.Inbox, AppRoute.MessageRequests, is AppRoute.Chat -> MenuPage.Inbox
    AppRoute.Together, AppRoute.Spaces, AppRoute.SpaceSearch, is AppRoute.Forum, is AppRoute.ForumSearch,
    is AppRoute.Thread, is AppRoute.Space, is AppRoute.JoinClass, is AppRoute.ClassStories,
    -> MenuPage.Together
    AppRoute.Settings, is AppRoute.SettingsPart -> null
    else -> page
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
fun tabTapFor(tapped: MenuPage, current: MenuPage?): TabTap =
    if (tapped == current) TabTap.BackToTabRoot else TabTap.SwitchTab

/** The name of the argument that carries an [AppRoute.key] in a pushed screen's route. */
const val ROUTE_KEY_ARGUMENT: String = "key"

/** The route pattern of the shared screens pushed inside a page, for example "home/screen/{key}". */
val MenuPage.pushedScreenPattern: String
    get() = "$route/screen/{$ROUTE_KEY_ARGUMENT}"

/**
 * The concrete route that opens a shared screen inside a page.
 *
 * @param page the page whose history the screen joins.
 * @param appRoute the screen to open.
 * @return for example "library/screen/story%2F123"; the key is URL-encoded so its "/" stays one
 *   argument. The navigation library decodes it before the screen reads it.
 */
fun pushedScreenRoute(page: MenuPage, appRoute: AppRoute): String {
    val encodedKey = URLEncoder.encode(appRoute.key, "UTF-8") // the String overload: the Charset one needs Android 13
    return "${page.route}/screen/$encodedKey"
}
