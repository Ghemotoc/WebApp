/*
 * The first screen of each tab, and of Search (APPS-ANDROID-1; agreed with APPS Apple, 17 Dec 2026).
 * Who calls it: the Android frame (PhoneFrame in androidApp) and the iPhone bridges in iosMain.
 * What it calls next: the first screen of each area, with the Continue bar over its foot on a phone
 * (S1-E16-48) and staff's notice over its top (S1-E16-101).
 *
 * The frames own the bars, safe areas and back gestures. A root screen fills the space it is
 * given and keeps its own content clear of the system bars through the modifier it receives.
 */
package tech.ghemotoc.ui.navigation

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import tech.ghemotoc.ui.account.AccountClosingGate
import tech.ghemotoc.ui.account.noteBeingHere
import tech.ghemotoc.ui.continuing.WithContinueBar
import tech.ghemotoc.ui.home.HomeScreen
import tech.ghemotoc.ui.library.LibraryScreen
import tech.ghemotoc.ui.profile.ProfileRoot
import tech.ghemotoc.ui.search.SearchScreen
import tech.ghemotoc.ui.write.WriteRoot

/**
 * Draws the root screen of one tab.
 *
 * @param destination which tab to draw.
 * @param modifier size and padding from the frame (the frame passes the space left by its bars).
 */
@Composable
fun TabRoot(destination: TopLevelDestination, modifier: Modifier = Modifier) {
    NoticeOverPage(modifier.noteBeingHere(), isHome = destination == TopLevelDestination.Home) { page ->
        // A closing account sees one page, whichever tab is open.
        AccountClosingGate(page) {
            // Each branch is the entry point an area builder replaces with its screen.
            WithContinueBar(destination, page) { room ->
                when (destination) {
                    TopLevelDestination.Home -> HomeScreen(room)
                    TopLevelDestination.Library -> LibraryScreen(room)
                    TopLevelDestination.Write -> WriteRoot(room)
                    TopLevelDestination.Profile -> ProfileRoot(room)
                }
            }
        }
    }
}

/**
 * Draws the iPhone's Search tab, which sits apart from the four others. Android has no such tab:
 * Home's search button opens AppRoute.Search inside the Home tab.
 *
 * @param modifier size and padding from the frame.
 */
@Composable
fun SearchRoot(modifier: Modifier = Modifier) {
    NoticeOverPage(modifier.noteBeingHere()) { page ->
        AccountClosingGate(page) { SearchScreen(page) }
    }
}
