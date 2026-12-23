/*
 * Where the Continue reading strip shows (APPS-HUB-9; the app boards, kept by Robert, 4 Dec 2026).
 * Who calls it: ContinueStripPlace, and the unit tests.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.continuing

import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.navigation.TopLevelDestination

/** One screen, as the strip sees it. */
sealed interface StripScreen {
    /** The first screen of a tab. */
    data class Tab(val destination: TopLevelDestination) : StripScreen

    /** The iPhone's Search tab. */
    data object SearchTab : StripScreen

    /** A screen opened on top of a tab. */
    data class Pushed(val route: AppRoute) : StripScreen
}

/**
 * Whether the strip shows on [screen]. Home has its own Continue card and a story's page its own
 * Continue button; the reader is where the strip leads; logging in, joining, editing a shelf or
 * the profile and closing the account are forms, which nothing should pull the member away from.
 *
 * @param storySlug the story the strip offers.
 */
fun showsContinueStrip(screen: StripScreen, storySlug: String): Boolean = when (screen) {
    is StripScreen.Tab -> screen.destination != TopLevelDestination.Home
    StripScreen.SearchTab -> true
    is StripScreen.Pushed -> when (val route = screen.route) {
        is AppRoute.Story -> route.storySlug != storySlug
        is AppRoute.Chapter, is AppRoute.EditShelf -> false
        AppRoute.LogIn, AppRoute.Join, AppRoute.FinishJoining -> false
        is AppRoute.SettingsPart -> route.page != SettingsPage.EditProfile && route.page != SettingsPage.DeleteAccount
        else -> true
    }
}
