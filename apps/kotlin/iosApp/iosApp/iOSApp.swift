// The iPhone app's entry point (APPS-1, ADR 0017).
// Who calls it: iOS, when someone opens the app.
// What it calls next: AppLanguage, so the shared screens speak the tab bar's language (APPS-IOS-2),
// AppDatabase, which builds the one connection to the database (APPS-IOS-8), PhoneNotificationsDelegate,
// which hears about notifications (S1-E16-42c), then ContentView, which draws Apple's tab bar hosting the
// shared Kotlin screens (APPS-IOS-1).
import SharedUi
import SwiftUI

@main
struct iOSApp: App {
    /// Apple tells only an app delegate the device's address and which notification was pressed (S1-E16-42c).
    @UIApplicationDelegateAdaptor(PhoneNotificationsDelegate.self) private var phoneNotifications

    /// Runs once at launch, before any Compose screen exists and reads a text.
    init() {
        AppLanguage.applyToSharedScreens()
        AppDatabase.connect()
        PhoneNotificationsBridgeKt.connectPhoneNotifications()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                // The website sends a member back here after the age check (S1-E16-21).
                .onOpenURL { address in
                    PhoneShellBridgeKt.openedWithAddress(address: address.absoluteString)
                }
        }
    }
}
