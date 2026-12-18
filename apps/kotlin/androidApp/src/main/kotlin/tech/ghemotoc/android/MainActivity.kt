/*
 * The Android app's only activity (APPS-1; the frame since APPS-ANDROID-1).
 * Who calls it: Android, when someone opens the app (AndroidManifest.xml).
 * What it calls next: PhoneFrame, the Material 3 frame with the bottom bar, which draws the
 * shared screens from :shared:ui.
 */
package tech.ghemotoc.android

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import tech.ghemotoc.android.frame.PhoneFrame
import tech.ghemotoc.ui.theme.GhemotocTheme

/** Hosts the phone frame, drawn edge to edge with the system bars kept clear. */
class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        // Step 1: draw behind the status and navigation bars; the frame keeps content in the safe area.
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)

        // Step 2: show the frame in the generated theme (APPS-2c: colours from src/styles/tokens.css),
        // by day or at night following the phone's dark theme setting.
        setContent {
            GhemotocTheme {
                PhoneFrame()
            }
        }
    }
}
