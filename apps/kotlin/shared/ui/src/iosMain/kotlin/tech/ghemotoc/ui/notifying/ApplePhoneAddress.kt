/*
 * Apple's side of notifications (S1-E16-42c).
 * Who calls it: PhoneNotifications in :shared:data, which decides when; PhoneNotificationsBridge.kt
 * connects it and hands it what Apple answers.
 * What it calls next: Apple's UNUserNotificationCenter for the question, and UIApplication for the address.
 *
 * The address goes straight to our database and never through Google (Vera, 1 Jan 2027). It is never
 * logged, so what goes wrong isn't either.
 */
package tech.ghemotoc.ui.notifying

import kotlin.coroutines.resume
import kotlin.time.Duration.Companion.seconds
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeoutOrNull
import platform.Foundation.NSBundle
import platform.Foundation.NSURL
import platform.UIKit.UIApplication
import platform.UIKit.UIApplicationOpenNotificationSettingsURLString
import platform.UIKit.registerForRemoteNotifications
import platform.UIKit.unregisterForRemoteNotifications
import platform.UserNotifications.UNAuthorizationOptionAlert
import platform.UserNotifications.UNAuthorizationOptionSound
import platform.UserNotifications.UNAuthorizationStatusDenied
import platform.UserNotifications.UNAuthorizationStatusNotDetermined
import platform.UserNotifications.UNUserNotificationCenter
import tech.ghemotoc.data.PhoneAddressSource
import tech.ghemotoc.data.PhonePermission

/** Without a connection Apple doesn't answer at all; the next visit asks again. */
private val LONGEST_WAIT = 15.seconds

/** The key in Info.plist that Config.xcconfig fills in with YES or NO. */
private const val READY_KEY = "GhemotocPushNotifications"

/** This iPhone's or iPad's address at Apple. */
internal object ApplePhoneAddress : PhoneAddressSource {
    override val platform = "ios"

    override val isReady: Boolean = NSBundle.mainBundle.objectForInfoDictionaryKey(READY_KEY) == "YES"

    /** Apple's answer that is on its way. Read and changed on the main thread only. */
    private var waiting: CompletableDeferred<String?>? = null

    override suspend fun permission(): PhonePermission = suspendCancellableCoroutine { answer ->
        UNUserNotificationCenter.currentNotificationCenter().getNotificationSettingsWithCompletionHandler { settings ->
            answer.resume(
                when (settings?.authorizationStatus) {
                    UNAuthorizationStatusNotDetermined, null -> PhonePermission.NotAsked
                    UNAuthorizationStatusDenied -> PhonePermission.Refused
                    else -> PhonePermission.Allowed
                },
            )
        }
    }

    /** Apple shows its question only the first time; after that it gives the same answer again. */
    override suspend fun askPermission(): Boolean = suspendCancellableCoroutine { answer ->
        val wanted = UNAuthorizationOptionAlert or UNAuthorizationOptionSound
        UNUserNotificationCenter.currentNotificationCenter()
            .requestAuthorizationWithOptions(wanted) { isAllowed, _ -> answer.resume(isAllowed) }
    }

    override fun openPhoneSettings() {
        val page = NSURL.URLWithString(UIApplicationOpenNotificationSettingsURLString) ?: return
        UIApplication.sharedApplication.openURL(page, options = emptyMap<Any?, Any>(), completionHandler = null)
    }

    override suspend fun address(): String? = withContext(Dispatchers.Main) {
        // Apple can change the address, so it is asked each time and never kept on the device.
        val answer = waiting ?: CompletableDeferred<String?>().also { waiting = it }
        UIApplication.sharedApplication.registerForRemoteNotifications()
        withTimeoutOrNull(LONGEST_WAIT) { answer.await() }.also { waiting = null }
    }

    override suspend fun forget() = withContext(Dispatchers.Main) {
        UIApplication.sharedApplication.unregisterForRemoteNotifications()
    }

    /**
     * Apple answered.
     *
     * @param address null when it gave none, such as without a connection.
     * @return true when address() was waiting for it; false when Apple gave a new one by itself.
     */
    fun answered(address: String?): Boolean = waiting?.complete(address) ?: false
}
