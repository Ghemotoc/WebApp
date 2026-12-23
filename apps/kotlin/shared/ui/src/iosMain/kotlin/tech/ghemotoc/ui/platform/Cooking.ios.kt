/*
 * The iPhone's part of Cook view (S1-E16-26).
 * Who calls it: CookView and RunTimers, through the expect functions in commonMain.
 * What it calls next: UIKit's idle timer and AudioToolbox.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import platform.AudioToolbox.AudioServicesPlayAlertSound
import platform.UIKit.UIApplication

/** The iPhone's own short alert; it also vibrates where the ringer is off. */
private const val ALERT_SOUND = 1005u

/** The iPhone locks itself again as soon as the page is gone. */
@Composable
actual fun KeepScreenOn() {
    DisposableEffect(Unit) {
        UIApplication.sharedApplication.idleTimerDisabled = true
        onDispose { UIApplication.sharedApplication.idleTimerDisabled = false }
    }
}

/** The alert. */
@Composable
actual fun rememberTimerSound(): () -> Unit = { AudioServicesPlayAlertSound(ALERT_SOUND) }
