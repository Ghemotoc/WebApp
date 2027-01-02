/*
 * Receives what Google sends to this phone (S1-E16-42).
 * Who calls it: Android, when a message comes or the phone's address changes, also while the app is
 * closed. Google's own code draws the notification then, in the channel the manifest names.
 * What it calls next: PhoneNotifications, for a new address.
 *
 * While the app is open nothing is drawn: the Inbox shows the note already.
 */
package tech.ghemotoc.android.notifying

import com.google.firebase.messaging.FirebaseMessagingService
import tech.ghemotoc.android.data.AppBackend

/** The app's side of Google's service. */
class NotificationService : FirebaseMessagingService() {
    override fun onCreate() {
        super.onCreate()
        // The app may be closed, and Firebase doesn't start by itself here (AndroidManifest.xml).
        startFirebase(this)
    }

    override fun onNewToken(token: String) = AppBackend.backend.phoneNotifications.addressChanged(token)
}
