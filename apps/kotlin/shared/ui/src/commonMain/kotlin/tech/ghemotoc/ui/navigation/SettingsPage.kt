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

    /** The email address, the ways to log in and the devices that are logged in. */
    EmailAndSignIn("sign-in"),

    /** Another email address. */
    ChangeEmail("change-email"),

    /** Day or night. */
    Appearance("appearance"),

    /** How chapters look. */
    Reading("reading"),

    /** Which emails arrive. */
    Notifications("notifications"),

    /** What others see. */
    Privacy("privacy"),

    /** What moderators decided, and what came of the member's reports. */
    ReportsAndDecisions("reports"),

    /** Who may start a chat. */
    Messages("messages"),

    /** Accounts the member blocked. */
    BlockedAccounts("blocked"),

    /** The county, what to read and write, and topics. */
    Likes("likes"),

    /** The language of the app and of the stories. */
    Language("language"),

    /** The languages stories are read in. */
    StoryLanguages("story-languages"),

    /** A copy of the data. */
    DownloadData("download"),

    /** What the member asked us to do with their data. */
    DataRequests("data-requests"),

    /** The ways to get help. */
    Help("help"),

    /** The help pages, by topic, with their search. */
    HelpCenter("help-center"),

    /** What the member asked support, with the answers. */
    SupportRequests("requests"),

    /** Other ways to write, for authorities too. */
    ContactUs("contact"),

    /** The list of legal pages. */
    Legal("legal"),

    /** Closing the account. */
    DeleteAccount("delete-account"),
    ;

    companion object {
        /** The page for a saved name, or null when this version of the app has no such page. */
        fun named(pageName: String): SettingsPage? = entries.firstOrNull { it.pageName == pageName }
    }
}
