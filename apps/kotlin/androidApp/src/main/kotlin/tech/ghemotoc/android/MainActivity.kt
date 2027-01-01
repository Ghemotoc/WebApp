/*
 * The Android app's only activity (APPS-1; the frame since APPS-ANDROID-1).
 * Who calls it: Android, when someone opens the app (AndroidManifest.xml).
 * What it calls next: PhoneFrame, the Material 3 frame with the bottom bar, which draws the
 * shared screens from :shared:ui, and AppBackend, the database the screens read (APPS-ANDROID-9).
 */
package tech.ghemotoc.android

import android.content.Context
import android.content.res.Configuration
import android.graphics.Color
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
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
        enableEdgeToEdge(statusBarStyle = clearBars(), navigationBarStyle = clearBars())
        super.onCreate(savedInstanceState)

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

    /**
     * See-through system bars: dark icons (clock, battery, the three buttons) by day and light ones
     * at night, following the look in use, as the theme does.
     *
     * The look is named here on purpose. Android's automatic style lays a white veil behind the three
     * buttons, and puts it back when something about the phone changes while the app is open. The
     * page color that the frame paints there (SystemBarBackdrop, APPS-ANDROID-3) then gets that veil.
     */
    private fun clearBars(): SystemBarStyle {
        val look = resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
        return if (look == Configuration.UI_MODE_NIGHT_YES) {
            SystemBarStyle.dark(Color.TRANSPARENT)
        } else {
            SystemBarStyle.light(scrim = Color.TRANSPARENT, darkScrim = Color.TRANSPARENT)
        }
    }
}
