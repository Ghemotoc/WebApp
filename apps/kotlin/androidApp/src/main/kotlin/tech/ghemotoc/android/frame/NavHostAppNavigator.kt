/*
 * The Android side of AppNavigator: shared screens open and close screens on the frame's
 * back stack, so the system back gesture (with its predictive preview) closes them
 * (APPS-ANDROID-2).
 * Who calls it: shared screens, through LocalAppNavigator, which PhoneFrame provides.
 * What it calls next: the navigation library's NavHostController.
 */
package tech.ghemotoc.android.frame

import androidx.lifecycle.Lifecycle
import androidx.navigation.NavHostController
import tech.ghemotoc.ui.navigation.AppNavigator
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.MenuPage

/**
 * Opens shared screens inside the tab that is open.
 *
 * @param navController the frame's back stack.
 */
class NavHostAppNavigator(private val navController: NavHostController) : AppNavigator {
    override fun open(route: AppRoute) {
        // Step 0: ignore a second tap while the first screen change is still running. Without
        // this, a quick double tap on a story card opens the story twice, and Back then shows the
        // same story again (skill review, 18 Dec 2026). The screen on top is RESUMED only once
        // the change has finished.
        val screenOnTop = navController.currentBackStackEntry ?: return
        if (!screenOnTop.lifecycle.currentState.isAtLeast(Lifecycle.State.RESUMED)) return

        // Step 1: find the open tab. Outside the tabs the screen joins the start tab, so the
        // bottom bar comes back with it.
        val screenRoute = screenOnTop.destination.route
        val page = pageForScreen(screenRoute) ?: MenuPage.start

        // Step 2: push the screen on that tab's history.
        navController.navigate(pushedScreenRoute(page, route))
    }

    override fun back() {
        // A tab's first screen has nothing behind it. Settings asks to go back once the log-out is done, and
        // by then its page is gone already (S1-E16-92).
        val screenRoute = navController.currentBackStackEntry?.destination?.route
        if (MenuPage.entries.any { it.rootRoute == screenRoute }) return
        // The same as the system back gesture: one screen back, never out of the app from here.
        navController.navigateUp()
    }
}
