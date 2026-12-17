/*
 * The Android app's only activity (APPS-1).
 * Who calls it: Android, when someone opens the app (AndroidManifest.xml).
 * What it calls next: App() in :shared:ui, which draws every screen.
 */
package tech.ghemotoc.android

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import tech.ghemotoc.ui.App

/** Hosts the shared Compose screens, drawn edge to edge with the system bars kept clear. */
class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        // Step 1: draw behind the status and navigation bars; screens keep content in the safe area.
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)

        // Step 2: show the shared app.
        setContent { App() }
    }
}
