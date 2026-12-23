/*
 * Android's part of Cook view (S1-E16-26).
 * Who calls it: CookView and RunTimers, through the expect functions in commonMain.
 * What it calls next: the view's keepScreenOn and Android's ToneGenerator.
 */
package tech.ghemotoc.ui.platform

import android.media.AudioManager
import android.media.ToneGenerator
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.platform.LocalView

/** Loud enough beside a stove, on the alarm's own volume. */
private const val VOLUME = 60

/** How long the sound lasts, and how long the phone needs to finish it. */
private const val SOUND_MILLIS = 400
private const val RELEASE_AFTER_MILLIS = 800L

/** Android turns the screen off again by itself once no view asks for it. */
@Composable
actual fun KeepScreenOn() {
    val view = LocalView.current
    DisposableEffect(view) {
        view.keepScreenOn = true
        onDispose { view.keepScreenOn = false }
    }
}

/** Android's own two-tone beep. */
@Composable
actual fun rememberTimerSound(): () -> Unit {
    val view = LocalView.current
    return remember(view) {
        {
            try {
                val tone = ToneGenerator(AudioManager.STREAM_ALARM, VOLUME)
                tone.startTone(ToneGenerator.TONE_PROP_BEEP2, SOUND_MILLIS)
                view.postDelayed(tone::release, RELEASE_AFTER_MILLIS)
            } catch (_: RuntimeException) {
                // Every sound channel is taken: the button still says that the time is up.
            }
        }
    }
}
