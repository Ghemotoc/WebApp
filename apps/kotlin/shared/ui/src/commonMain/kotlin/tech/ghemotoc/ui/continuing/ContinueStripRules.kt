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
 * The strip is off (Robert, 23 Dec 2026, with the new look): Continue is a card on Home. The place
 * it can stand stays described below, because a tablet's left bar shows Continue again (S1-E16-18g).
 */
private const val IS_STRIP_ON = false

/** Whether the strip shows on [screen] now. @param storySlug the story it offers. */
fun showsContinueStrip(screen: StripScreen, storySlug: String): Boolean =
    IS_STRIP_ON && hasRoomForContinueStrip(screen, storySlug)

/**
 * Whether [screen] is a place for the strip. Home has its own Continue card and a story's page its own
 * Continue button; the reader is where the strip leads; writing a chapter, logging in, joining,
 * editing a shelf or the profile and closing the account are work that nothing should pull the
 * member away from.
 *
 * @param storySlug the story the strip offers.
 */
fun hasRoomForContinueStrip(screen: StripScreen, storySlug: String): Boolean = when (screen) {
    is StripScreen.Tab -> screen.destination != TopLevelDestination.Home
    StripScreen.SearchTab -> true
    is StripScreen.Pushed -> when (val route = screen.route) {
        is AppRoute.Story -> route.storySlug != storySlug
        is AppRoute.Chapter, is AppRoute.ChapterEditor, is AppRoute.EditShelf -> false
        AppRoute.LogIn, AppRoute.Join, AppRoute.FinishJoining -> false
        is AppRoute.SettingsPart -> route.page != SettingsPage.EditProfile && route.page != SettingsPage.DeleteAccount
        else -> true
    }
}
