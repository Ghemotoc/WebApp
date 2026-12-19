// Connects the iPhone app to the database once, at launch (APPS-IOS-8, APPS Apple; data layer APPS-3).
// Who calls it: iOSApp.init(), before the first screen draws.
// What it calls next: PhoneBackendKt.connectPhoneBackend in shared/ui (iosMain), which checks the
// settings through BackendConfig and builds the one GhemotocBackend the shared screens read from.
//
// The host and public key come from Config.xcconfig through Info.plist, never from code
// (CLAUDE.md, "Names and domains are settings"). A build with no database settings still opens:
// the shared screens then show their "could not load" state instead of the app crashing.
import Foundation
import OSLog
import SharedUi

enum AppDatabase {
    /// Info.plist keys filled from the DATABASE_HOST and DATABASE_PUBLIC_KEY build settings.
    private static let hostKey = "GhemotocDatabaseHost"
    private static let publicKeyKey = "GhemotocDatabasePublicKey"

    /// Messages about the build settings only: never a key, an email or anything a member typed
    /// (CLAUDE.md rule 12).
    private static let log = Logger(subsystem: "tech.ghemotoc.app", category: "database")

    /// Builds the shared backend from the build settings. Safe to call more than once.
    static func connect() {
        // Step 1: read both values; a missing key counts as an empty value.
        let host = setting(hostKey)
        let publicKey = setting(publicKeyKey)
        // Step 2: no host means this build has no database yet (the repository default).
        guard !host.isEmpty else {
            log.notice("No database host in the build settings; screens will show the could-not-load state.")
            return
        }
        // Step 3: Kotlin checks the values and builds the client; it returns a problem or nil.
        if let problem = PhoneBackendKt.connectPhoneBackend(databaseHost: host, publicKey: publicKey) {
            log.error("Database settings refused: \(problem, privacy: .public)")
        }
    }

    /// The Info.plist string for [key], trimmed, or "" when it is missing.
    private static func setting(_ key: String) -> String {
        let value = Bundle.main.object(forInfoDictionaryKey: key) as? String ?? ""
        return value.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
