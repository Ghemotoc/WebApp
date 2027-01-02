/*
 * The pictures of Settings, Help and Legal (S1-E16-22), with the windows a member opens there.
 * Who calls it: ScreenPicturesTest, over answers/settings-pages.json, which is written by hand.
 * What it calls next: nothing; it only lists what to open.
 */
package tech.ghemotoc.android.pictures

import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val LARGEST = 2f

/** The row with a moderator's question, in answers/settings-pages.json. */
private const val ABOUT_REPORT = "About report R-000031 (Spam)"

/** One settings page, under the name "settings-help". */
private fun shotOf(page: SettingsPage): Shot =
    Shot("settings-${page.pageName}", TopLevelDestination.Profile, AppRoute.SettingsPart(page))

/** A page opened from a settings page. */
private fun pushed(name: String, route: AppRoute): Shot = Shot(name, TopLevelDestination.Profile, route)

/** Every settings page, the pages behind them and their windows. */
internal fun settingsShots(): List<Shot> {
    val settings = pushed("settings", AppRoute.Settings)
    val help = shotOf(SettingsPage.Help)
    val center = shotOf(SettingsPage.HelpCenter)
    val legal = pushed("legal-document", AppRoute.LegalDocument("guidelines"))
    val request = pushed("support-request", AppRoute.SupportRequest(1042))
    val delete = shotOf(SettingsPage.DeleteAccount)
    val reports = shotOf(SettingsPage.ReportsAndDecisions)
    val requests = shotOf(SettingsPage.DataRequests)
    val decision = pushed("decision", AppRoute.Decision("S-000041"))
    return SettingsPage.entries.map(::shotOf) + listOf(
        shotOf(SettingsPage.Language).copy(name = "settings-language-sv", language = "sv"),
        settings.copy(name = "settings-list-large", textSize = LARGEST),
        // A moderator's question about a report stands first (S1-E16-97).
        settings.copy(name = "window-report-question", taps = listOf(ABOUT_REPORT)),
        settings.copy(name = "window-report-question-missing", taps = listOf(ABOUT_REPORT, "Send answer")),
        settings.copy(name = "window-report-question-large", textSize = LARGEST, taps = listOf(ABOUT_REPORT)),
        // Data requests: the question, more time, and a copy with its files (S1-E16-100).
        requests.copy(name = "settings-data-requests-foot", isAtFoot = true),
        requests.copy(name = "settings-data-requests-night", device = Device.PhoneNight),
        requests.copy(name = "settings-data-requests-large", textSize = LARGEST),
        requests.copy(name = "settings-data-requests-large-foot", textSize = LARGEST, isAtFoot = true),
        requests.copy(name = "settings-data-requests-tablet", device = Device.Tablet),
        shotOf(SettingsPage.Messages).copy(name = "settings-messages-night", device = Device.PhoneNight),
        shotOf(SettingsPage.Language).copy(name = "settings-language-ro", language = "ro"),
        shotOf(SettingsPage.Privacy).copy(name = "settings-privacy-ro-large", language = "ro", textSize = LARGEST),
        help.copy(name = "window-ask-for-help", taps = listOf("Ask for help")),
        help.copy(name = "window-ask-for-help-missing", taps = listOf("Ask for help", "Send")),
        help.copy(name = "window-report-a-bug", taps = listOf("Report a bug")),
        help.copy(name = "window-report-a-bug-ro-large", language = "ro", textSize = LARGEST, taps = listOf("Raportează o eroare")),
        center.copy(name = "help-typed", typed = "chapter"),
        center.copy(name = "help-found", searchFor = "chapter"),
        center.copy(name = "help-found-large", searchFor = "chapter", textSize = LARGEST),
        pushed("help-topic", AppRoute.HelpTopic("Writing")),
        pushed("help-page", AppRoute.HelpPage("schedule-a-chapter")),
        request,
        request.copy(name = "support-request-night", device = Device.PhoneNight),
        pushed("support-request-closed", AppRoute.SupportRequest(988)),
        legal,
        legal.copy(name = "legal-document-open", taps = listOf(FULL_TEXT), scrolledTo = CLOSE_TEXT),
        // The languages of the text stand in one menu (S1-E16-76).
        legal.copy(name = "legal-document-ro", taps = listOf("Language: English", "Română")),
        legal.copy(name = "legal-document-large", textSize = LARGEST),
        legal.copy(name = "legal-document-tablet", device = Device.Tablet),
        reports.copy(name = "settings-reports-night", device = Device.PhoneNight),
        reports.copy(name = "settings-reports-ro-large", language = "ro", textSize = LARGEST),
        reports.copy(name = "settings-reports-tablet", device = Device.Tablet),
        decision,
        pushed("sent-report", AppRoute.SentReport("R-000022")),
        // A report that waits has nothing to appeal yet.
        pushed("sent-report-waiting", AppRoute.SentReport("R-000031")),
        pushed("sent-report-night", AppRoute.SentReport("R-000022")).copy(device = Device.PhoneNight),
        pushed("sent-report-ro-large", AppRoute.SentReport("R-000022")).copy(language = "ro", textSize = LARGEST),
        decision.copy(name = "decision-foot", isAtFoot = true),
        decision.copy(name = "decision-night", device = Device.PhoneNight, isAtFoot = true),
        decision.copy(name = "decision-ro-large", language = "ro", textSize = LARGEST),
        decision.copy(name = "decision-tablet", device = Device.Tablet),
        pushed("decision-appealed", AppRoute.Decision("S-000012")).copy(isAtFoot = true),
        decision.copy(name = "window-appeal", taps = listOf("Appeal this decision")),
        decision.copy(name = "window-appeal-missing", taps = listOf("Appeal this decision", "Send the appeal")),
        delete.copy(name = "settings-delete-account-large", textSize = LARGEST),
        delete.copy(name = "settings-delete-account-ro", language = "ro"),
    )
}

/** The link under the first numbered part, as a screen reader says it. */
private const val FULL_TEXT = "1. Fiction is free, people are real: full text"

/** The same link once the text is open. */
private const val CLOSE_TEXT = "1. Fiction is free, people are real: close the full text"
