/*
 * Apple's Mail on an iPhone or iPad (S1-E16-21).
 * Who calls it: the pages that say an email is on its way, through the expect function in commonMain.
 * What it calls next: UIApplication. The address "message:" opens Mail at its inbox; Info.plist lists
 * it under LSApplicationQueriesSchemes, without which iOS says no app can open it.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import platform.Foundation.NSURL
import platform.UIKit.UIApplication

/** Mail, or null when the person removed it from the phone. */
@Composable
actual fun rememberOpenEmailApp(): (() -> Unit)? = remember {
    val inbox = NSURL.URLWithString("message://")
    if (inbox == null || !UIApplication.sharedApplication.canOpenURL(inbox)) {
        null
    } else {
        { UIApplication.sharedApplication.openURL(inbox, options = emptyMap<Any?, Any>(), completionHandler = null) }
    }
}
