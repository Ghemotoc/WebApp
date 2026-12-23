/*
 * Google's or Apple's sign-in page on Android, in a browser tab inside the app (APPS-SOCIAL-1).
 * Who calls it: SignInScreen, through the expect function in commonMain, and the app's
 * CompanyReturnActivity, which Android opens with the return address.
 * What it calls next: Custom Tabs, which falls back to the phone's own browser.
 */
package tech.ghemotoc.ui.platform

import android.content.ActivityNotFoundException
import androidx.browser.customtabs.CustomTabsIntent
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.platform.LocalContext
import androidx.core.net.toUri
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LifecycleEventEffect

/**
 * Keeps the return address between the moment Android hands it over and the moment Log in is back
 * on screen. In memory only: the code in it is a secret, and works once.
 */
object CompanyReturns {
    private var waiting: String? = null

    /** Keeps [returnAddress]; the newest one wins. */
    fun keep(returnAddress: String?) {
        waiting = returnAddress
    }

    /** Gives the address once, or null when there is none. */
    fun take(): String? = waiting.also { waiting = null }
}

/** A Custom Tab; coming back to the app is what ends it. */
@Composable
actual fun CompanyPage(address: String?, events: CompanyPageEvents) {
    val context = LocalContext.current
    LaunchedEffect(address) {
        if (address == null) return@LaunchedEffect
        try {
            CustomTabsIntent.Builder().build().launchUrl(context, address.toUri())
            events.pageOpened()
        } catch (_: ActivityNotFoundException) {
            // A phone without any browser: the person is told, and can use an email address.
            events.pageFailed()
        }
    }
    // The address, if there is one, was kept just before the app came back. This also finds it when
    // Android had closed the app meanwhile and opened it again on Log in.
    LifecycleEventEffect(Lifecycle.Event.ON_RESUME) { events.pageClosed(CompanyReturns.take()) }
}
