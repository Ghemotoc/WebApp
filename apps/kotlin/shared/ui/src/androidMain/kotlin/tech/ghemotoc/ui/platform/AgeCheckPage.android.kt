/*
 * Didit's page on Android, in a browser tab inside the app (S1-E16-21).
 * Who calls it: AgeCheckScreen, through the expect function in commonMain.
 * What it calls next: Custom Tabs, which falls back to the phone's own browser. The way back goes
 * through the app's CompanyReturnActivity, which closes the tab.
 */
package tech.ghemotoc.ui.platform

import android.content.ActivityNotFoundException
import androidx.browser.customtabs.CustomTabsIntent
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.platform.LocalContext
import androidx.core.net.toUri

/** A Custom Tab. Closing it resumes the app, and the screen asks by itself then, so onClosed isn't needed. */
@Composable
actual fun AgeCheckPage(address: String?, events: AgeCheckPageEvents) {
    val context = LocalContext.current
    LaunchedEffect(address) {
        if (address == null) return@LaunchedEffect
        try {
            CustomTabsIntent.Builder().build().launchUrl(context, address.toUri())
            events.onOpened()
        } catch (_: ActivityNotFoundException) {
            events.onFailed()
        }
    }
}
