// The iPhone app's entry point (APPS-1, ADR 0017).
// Who calls it: iOS, when someone opens the app.
// What it calls next: ContentView, which hosts the shared Kotlin screens.
// Apple's own tab bar and navigation will live in this SwiftUI layer (APPS Apple).
import SwiftUI

@main
struct iOSApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
