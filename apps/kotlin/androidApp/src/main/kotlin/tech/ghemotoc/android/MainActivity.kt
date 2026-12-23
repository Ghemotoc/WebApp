/*
 * The Android app's only activity (APPS-1; the frame since APPS-ANDROID-1).
 * Who calls it: Android, when someone opens the app (AndroidManifest.xml).
 * What it calls next: PhoneFrame, the Material 3 frame with the bottom bar, which draws the
 * shared screens from :shared:ui, and AppBackend, the database the screens read (APPS-ANDROID-9).
 */
package tech.ghemotoc.android

import android.content.Context
import android.os.Build
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.runtime.CompositionLocalProvider
import tech.ghemotoc.android.data.AppBackend
import tech.ghemotoc.android.frame.PhoneFrame
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.platform.appChoicesFor
import tech.ghemotoc.ui.theme.GhemotocTheme

/** Hosts the phone frame, drawn edge to edge with the system bars kept clear. */
class MainActivity : ComponentActivity() {
    override fun attachBaseContext(newBase: Context) {
        super.attachBaseContext(newBase)
        // The look and language picked in Settings go over the phone's own before anything is drawn,
        // so the bars, the theme and every text follow them (S1-E16-22).
        applyOverrideConfiguration(appChoicesFor(newBase))
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        // Step 1: draw behind the status and navigation bars; the frame keeps content in the safe area.
        // The bar icons (clock, battery, the three buttons) turn dark by day and light at night,
        // following the look in use, as the theme below does.
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)

        // Step 1b: no grey veil behind the three buttons. Android adds one by default so the
        // buttons stay readable over any app; the frame paints the bar in the lilac bar colour
        // instead (SystemBarBackdrop), which the dark buttons read well on (APPS-ANDROID-3).
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            window.isNavigationBarContrastEnforced = false
        }

        // Step 2: show the frame in the generated theme (APPS-2c: colours from src/styles/tokens.css),
        // by day or at night following the phone's dark theme setting. Every shared screen reaches the
        // one backend through LocalGhemotocBackend: connected, or unavailable when the build has no
        // database settings, so screens show "could not load" instead of crashing (APPS-ANDROID-9).
        setContent {
            CompositionLocalProvider(LocalGhemotocBackend provides AppBackend.backend) {
                GhemotocTheme {
                    PhoneFrame()
                }
            }
        }
    }
}
