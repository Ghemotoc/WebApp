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
import androidx.compose.material3.MaterialTheme
import tech.ghemotoc.android.frame.PhoneFrame

/** Hosts the phone frame, drawn edge to edge with the system bars kept clear. */
class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        // Step 1: draw behind the status and navigation bars; the frame keeps content in the safe area.
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)

        // Step 2: show the frame. MaterialTheme is a stand-in: APPS-2c's generated GhemotocTheme
        // (colours from src/styles/tokens.css, day and night) replaces it here, with no other change.
        setContent {
            MaterialTheme {
                PhoneFrame()
            }
        }
    }
}
