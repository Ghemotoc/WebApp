// Makes the shared Compose screens use the same language as Apple's tab bar (APPS-IOS-2, APPS Apple).
// Who calls it: iOSApp.init(), once, before any screen is drawn.
// What it calls next: Foundation's Bundle and UserDefaults only.
//
// The problem it solves: SwiftUI picks the app's language from the languages the app has (ro, en)
// and the phone's list of preferred languages, falling back to Romanian (the development region).
// Compose resources on iOS read only the FIRST preferred language. On a Swedish phone with English
// second, SwiftUI shows English but Compose finds no Swedish texts and falls back to its default
// folder, which is Romanian (APPS-2b). The two halves of one screen would then disagree.
//
// The rule (Robert, 4 Dec 2026): the app follows the phone's language where we have it, otherwise
// Romanian. So this file works out that one language the way iOS does and tells Compose to use it,
// by putting it first in AppleLanguages for this run of the app only.
import Foundation

/// Works out the app's language and hands it to the shared Compose screens.
enum AppLanguage {
    /// Used when nothing else can be worked out: the app's development language (Robert, 4 Dec 2026).
    static let fallbackLanguage = "ro"

    /// Step 1 to 3 of the language choice; call once at launch, before Compose reads any text.
    static func applyToSharedScreens() {
        // Step 1: the language iOS itself chose for this app's own texts (the tab bar). This already
        // takes the member's choice in iOS Settings > Ghemotoc > Language into account (board X38b).
        let chosenLanguage = resolvedLanguage(
            available: Bundle.main.localizations,
            preferred: Locale.preferredLanguages
        )

        // Step 2: put it first in AppleLanguages in the "argument" domain. That domain lives only in
        // memory for this run (like a launch argument), so nothing is saved: the next launch works it
        // out again from the phone's current settings, and a later change in iOS Settings still wins.
        let argumentDomain = UserDefaults.argumentDomain
        var launchSettings = UserDefaults.standard.volatileDomain(forName: argumentDomain)
        launchSettings["AppleLanguages"] = [chosenLanguage]

        // Step 3: Compose reads NSLocale.preferredLanguages, which now starts with chosenLanguage.
        UserDefaults.standard.setVolatileDomain(launchSettings, forName: argumentDomain)
    }

    /// Picks the app's language the way iOS picks a bundle's localisation.
    ///
    /// - Parameters:
    ///   - available: the languages the app has texts for (Bundle.main.localizations); "Base" is ignored.
    ///   - preferred: the phone's preferred languages, most wanted first (Locale.preferredLanguages).
    /// - Returns: the first preferred language the app has, or ``fallbackLanguage`` when there is none.
    static func resolvedLanguage(available: [String], preferred: [String]) -> String {
        // Step 1: "Base" holds no texts of its own, so it is never a language to show.
        let realLanguages = available.filter { $0 != "Base" }

        // Step 2: Foundation's own matching (handles "en-GB" matching "en" and the like).
        let matches = Bundle.preferredLocalizations(from: realLanguages, forPreferences: preferred)

        // Step 3: no match at all means a language we don't have: Romanian.
        return matches.first ?? fallbackLanguage
    }
}
