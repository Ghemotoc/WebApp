/*
 * The pages of Settings (APPS-ME-1; board X32).
 * Who calls it: AppRoute.SettingsPart, the Settings list and RouteScreen.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.navigation

/** One page. @property pageName its stable name in a saved route; never change one. */
enum class SettingsPage(val pageName: String) {
    /** Pen name, username, headline, website and bio. */
    EditProfile("edit-profile"),

    /** How chapters look. */
    Reading("reading"),

    /** Which emails arrive. */
    Notifications("notifications"),

    /** What others see. */
    Privacy("privacy"),

    /** Who may start a chat. */
    Messages("messages"),

    /** Accounts the member blocked. */
    BlockedAccounts("blocked"),

    /** Closing the account. */
    DeleteAccount("delete-account"),
    ;

    companion object {
        /** The page for a saved name, or null when this version of the app has no such page. */
        fun named(pageName: String): SettingsPage? = entries.firstOrNull { it.pageName == pageName }
    }
}
