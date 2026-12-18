/*
 * The four tabs every phone app shows at the bottom (APPS-ANDROID-1; agreed with APPS Apple, 17 Dec 2026).
 * Who calls it: the Android frame (androidApp, PhoneFrame) and the iPhone frame (iosApp, SwiftUI
 * TabView through iosMain bridges). Both draw the tabs in this order.
 * What it calls next: nothing. Each tab's screen is TabRoot(); its words and icon come from
 * generated files (APPS-2b texts, APPS-2c icons) looked up by the keys below.
 *
 * Source: the native design canvases (Android design thread, 4 Dec 2026; iOS thread): the bottom
 * bar is Home, Library, Write, Profile. Search sits apart from the tabs (SearchRoot()).
 */
package tech.ghemotoc.ui.navigation

/**
 * One tab of the bottom bar.
 *
 * @property route a stable, plain name for the tab, used by the Android back stack and by
 *   saved state. It is never shown to anyone and never changes once released.
 * @property labelKey the i18next key of the tab's name in src/locales ("namespace:path"),
 *   read through the generated texts (APPS-2b). Never a typed word (CLAUDE.md rule 4).
 * @property iconName the line icon's name in the generated icon set (APPS-2c), drawn from the
 *   same SVG files as the website (CLAUDE.md rule 16).
 */
enum class TopLevelDestination(
    val route: String,
    val labelKey: String,
    val iconName: String,
) {
    /** Home: what to read next and what is new from followed writers. */
    Home(route = "home", labelKey = "common:nav.home", iconName = "home"),

    /** Library: the member's shelves and what they are reading. */
    Library(route = "library", labelKey = "common:nav.library", iconName = "library"),

    /** Write: the member's stories and the editor. */
    Write(route = "write", labelKey = "common:nav.write", iconName = "write"),

    /** Profile: the member's own page, settings and account. */
    Profile(route = "profile", labelKey = "account:settings.groups.profile", iconName = "profile"),
    ;

    companion object {
        /** The tab the app opens on. */
        val start: TopLevelDestination = Home

        /**
         * Finds a tab by its [route].
         *
         * @param route the value of [TopLevelDestination.route].
         * @return the tab, or null when no tab has that route (an old saved state, for example).
         */
        fun fromRoute(route: String?): TopLevelDestination? = entries.firstOrNull { it.route == route }
    }
}
