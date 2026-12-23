/*
 * How a screen opens another screen without knowing which phone it runs on (APPS-ANDROID-2;
 * agreed with APPS Apple, 17 Dec 2026).
 * Who calls it: every shared screen, through LocalAppNavigator.current.
 * Who provides it: the Android frame (PhoneFrame, on its NavHost: predictive back) and the iPhone
 * bridge (on the tab's NavigationStack: the native back swipe).
 */
package tech.ghemotoc.ui.navigation

import androidx.compose.runtime.staticCompositionLocalOf

/** Opens and closes screens on the platform's own back stack. */
interface AppNavigator {
    /**
     * Opens a screen on top of the current one, inside the tab that is open.
     *
     * @param route the screen to open.
     */
    fun open(route: AppRoute)

    /** Goes back one screen, as the system back gesture does. */
    fun back()
}

/**
 * The navigator for the screens below it. Each frame provides one around its screens; a screen
 * drawn without a frame (a preview, for example) fails loudly instead of doing nothing silently.
 */
val LocalAppNavigator = staticCompositionLocalOf<AppNavigator> {
    error("No AppNavigator: draw shared screens inside the Android or iPhone frame.")
}

/**
 * Whether a pushed screen draws its own Back button. Android's do; on iPhone Apple's navigation
 * bar already has one above the screen, so the bridge says false.
 */
val LocalDrawsBackButton = staticCompositionLocalOf { true }

/**
 * Whether the frame has a Search tab. The iPhone's does, so its bridge says true; elsewhere Home
 * has a search button.
 */
val LocalHasSearchTab = staticCompositionLocalOf { false }
