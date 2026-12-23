/*
 * The first screen of each tab, and of Search (APPS-ANDROID-1; agreed with APPS Apple, 17 Dec 2026).
 * Who calls it: the Android frame (PhoneFrame in androidApp) and the iPhone bridges in iosMain.
 * What it calls next: each area's screens, as the area builders add them (Hub and Read, Library,
 * Write, Together). Until then a tab draws an empty page; the frame around it already works.
 *
 * The frames own the bars, safe areas and back gestures. A root screen fills the space it is
 * given and keeps its own content clear of the system bars through the modifier it receives.
 */
package tech.ghemotoc.ui.navigation

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import tech.ghemotoc.ui.account.AccountClosingGate
import tech.ghemotoc.ui.home.HomeScreen
import tech.ghemotoc.ui.library.LibraryScreen
import tech.ghemotoc.ui.profile.ProfileRoot

/**
 * Draws the root screen of one tab.
 *
 * @param destination which tab to draw.
 * @param modifier size and padding from the frame (the frame passes the space left by its bars).
 */
@Composable
fun TabRoot(destination: TopLevelDestination, modifier: Modifier = Modifier) {
    // A closing account sees one page, whichever tab is open.
    AccountClosingGate(modifier) {
        // Each branch is the entry point an area builder replaces with its screen.
        when (destination) {
            TopLevelDestination.Home -> HomeScreen(modifier)
            TopLevelDestination.Library -> LibraryScreen(modifier)
            TopLevelDestination.Write -> EmptyRoot(modifier)
            TopLevelDestination.Profile -> ProfileRoot(modifier)
        }
    }
}

/**
 * Draws Search, which sits apart from the four tabs on both phones (the Android top bar's search
 * button, the iPhone's separate Search tab).
 *
 * @param modifier size and padding from the frame.
 */
@Composable
fun SearchRoot(modifier: Modifier = Modifier) {
    // The search screen comes with the Hub and Read builder; empty until then.
    AccountClosingGate(modifier) { EmptyRoot(modifier) }
}

/** A blank root that takes the space it is given, until an area builder adds the real screen. */
@Composable
private fun EmptyRoot(modifier: Modifier) {
    Box(modifier = modifier.fillMaxSize())
}
