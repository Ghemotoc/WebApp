/*
 * The pages of the menu at the side of a tablet (S1-E16-18g; board A01): the four tabs, then Search,
 * Inbox and Together, which a phone opens from Home.
 * Who calls it: the Android frame, which keeps a history for each page, and the iPad bridge.
 * What it calls next: TabRoot and RouteScreen draw the pages.
 */
package tech.ghemotoc.ui.navigation

import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import tech.ghemotoc.ui.account.AccountClosingGate

/**
 * One page of the menu, in the order they stand.
 *
 * @property route a stable, plain name, kept in saved state; never shown and never changed.
 * @property tab the tab of the bar at the foot that is this page, or null for a page only the menu has.
 * @property isForMembers true for a page a visitor has no use for.
 */
enum class MenuPage(val route: String, val tab: TopLevelDestination?, val isForMembers: Boolean = false) {
    Home(TopLevelDestination.Home.route, TopLevelDestination.Home),
    Library(TopLevelDestination.Library.route, TopLevelDestination.Library),
    Write(TopLevelDestination.Write.route, TopLevelDestination.Write),
    Profile(TopLevelDestination.Profile.route, TopLevelDestination.Profile),
    Search("search", tab = null),
    Inbox("inbox", tab = null, isForMembers = true),
    Together("together", tab = null, isForMembers = true),
    ;

    companion object {
        /** The page the app opens on. */
        val start: MenuPage = Home

        /** The page with this [route], or null when there is none (an old saved state, for example). */
        fun fromRoute(route: String?): MenuPage? = entries.firstOrNull { it.route == route }

        /** The page that is this [tab]. */
        fun of(tab: TopLevelDestination): MenuPage = entries.first { it.tab == tab }
    }
}

/**
 * Draws a page's first screen.
 *
 * @param hasMenu true while the menu is beside it. Without one, on a tablet that was made as small as
 *   a phone, Search, Inbox and Together have a Back button, which leads to Home.
 */
@Composable
fun MenuPageRoot(page: MenuPage, hasMenu: Boolean) {
    when (page) {
        MenuPage.Home, MenuPage.Library, MenuPage.Write, MenuPage.Profile -> TabRoot(checkNotNull(page.tab))
        MenuPage.Search -> OwnPage(AppRoute.Search, hasMenu)
        MenuPage.Inbox -> OwnPage(AppRoute.Inbox, hasMenu)
        MenuPage.Together -> OwnPage(AppRoute.Together, hasMenu)
    }
}

/** A page only the menu has, such as one of its shelves. A closing account sees one page, whatever is open. */
@Composable
internal fun OwnPage(route: AppRoute, hasMenu: Boolean) {
    CompositionLocalProvider(LocalIsMenuPage provides hasMenu) {
        AccountClosingGate(Modifier) { RouteScreen(route) }
    }
}
