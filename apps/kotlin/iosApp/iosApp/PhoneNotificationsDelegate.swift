// Hears from Apple about notifications (S1-E16-42c).
// Who calls it: iOS. iOSApp.swift makes it once.
// What it calls next: PhoneNotificationsBridgeKt in the SharedUi framework, which saves the address and finds
// the page of a pressed notification.
//
// The notification holds its kind and its number, nothing about the member or the story (Vera, 1 Jan 2027).
import SharedUi
import UIKit
import UserNotifications

final class PhoneNotificationsDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    /// The sender's names for the two values (server/push-notifications/apns.ts).
    private static let numberKey = "notification_id"
    private static let kindKey = "kind"

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // Set before launch ends, or a press that opens the app is lost (Apple, UNUserNotificationCenterDelegate).
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    /// The device has an address. The database keeps it as Apple's sender wants it: in hexadecimal.
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        PhoneNotificationsBridgeKt.phoneAddressAnswered(hexAddress: deviceToken.map { String(format: "%02x", $0) }.joined())
    }

    /// No address, such as without a connection. The app asks again the next time it opens.
    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        PhoneNotificationsBridgeKt.phoneAddressAnswered(hexAddress: nil)
    }

    /// The member pressed the notification.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let content = response.notification.request.content.userInfo
        PhoneNotificationsBridgeKt.notificationPressed(
            noteId: content[Self.numberKey] as? String,
            kind: content[Self.kindKey] as? String
        )
        completionHandler()
    }

    /// The app is open already: the notification still shows, without a sound over the story.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list])
    }
}
