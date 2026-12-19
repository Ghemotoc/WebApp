/*
 * Android's answer to systemReducesMotion() (APPS-ANDROID-8).
 * Who calls it: LoadingPlaceholder, through the expect function in commonMain.
 * What it calls next: Settings.Global, which holds the animator duration scale.
 */
package tech.ghemotoc.ui.state

import android.provider.Settings
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.platform.LocalContext

/**
 * True when Settings › Accessibility › Remove animations is on, which sets the animator duration
 * scale to 0. Developer options can set the same scale, and then the wave stops too.
 */
@Composable
actual fun systemReducesMotion(): Boolean {
    val context = LocalContext.current
    return remember(context) {
        // A missing value means the phone never changed it: normal speed, so the wave runs.
        val scale = Settings.Global.getFloat(context.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f)
        scale == 0f
    }
}
