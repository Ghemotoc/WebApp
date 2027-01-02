/*
 * What Apple tells the app about notifications (S1-E16-42c).
 * Who calls it: PhoneNotificationsDelegate.swift, which Apple calls, and RootTabView.swift, which opens
 * the page (Swift sees these functions as PhoneNotificationsBridgeKt.<name>).
 * What it calls next: PhoneNotifications for the address, routeForNotification() for the page.
 */
package tech.ghemotoc.ui.notifying

import kotlinx.coroutines.MainScope
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.launch
import platform.Foundation.NSLocale
import platform.Foundation.currentLocale
import platform.Foundation.languageCode
import tech.ghemotoc.ui.data.backendForScreens

/** The kind the sender gives a message about more than one note (S1-E16-42a). */
private const val SEVERAL = "several"

/** One press. @property isSeveral the message was about more than one note. */
private class PressedNotification(val noteId: String, val isSeveral: Boolean)

/** Presses wait here: one can open the app before there is a page. Only the newest counts. */
private val presses = Channel<PressedNotification>(Channel.CONFLATED)

/** Gives the shared code Apple's notifications. Call it once at launch, after the database is connected. */
fun connectPhoneNotifications() = backendForScreens.phoneNotifications.connect(ApplePhoneAddress)

/** Apple gave this device its address as [hexAddress], or none. It is never logged. */
fun phoneAddressAnswered(hexAddress: String?) {
    val isNews = !ApplePhoneAddress.answered(hexAddress)
    if (isNews && hexAddress != null) backendForScreens.phoneNotifications.addressChanged(hexAddress)
}

/** The member pressed a notification with the two values the sender gave it. */
fun notificationPressed(noteId: String?, kind: String?) {
    if (noteId != null) presses.trySend(PressedNotification(noteId, isSeveral = kind == SEVERAL))
}

/** Tells Swift which page to open for each press, for the app's life. */
fun watchPressedNotifications(onOpen: (routeKey: String) -> Unit) {
    MainScope().launch {
        for (press in presses) {
            val language = NSLocale.currentLocale.languageCode
            routeForNotification(backendForScreens, press.noteId, press.isSeveral, language)?.let { onOpen(it.key) }
        }
    }
}
