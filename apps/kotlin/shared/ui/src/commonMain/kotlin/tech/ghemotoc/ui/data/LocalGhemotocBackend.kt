/*
 * How a shared screen reaches the app's one GhemotocBackend (APPS-3).
 * Who calls it: each frame provides it once around its screens (iPhone: hostedScreen in
 * PhoneShellBridge.kt with phoneBackend; Android: MainActivity), and view models read it with
 * LocalGhemotocBackend.current to get the repositories they need.
 * What it calls next: nothing; it only carries the backend down the screen tree.
 *
 * Static because the backend never changes while the app runs, so nothing needs to redraw.
 * A frame that couldn't connect (no database settings, or refused ones) provides
 * GhemotocBackend.unavailable(), so each screen shows "could not load" instead of crashing.
 */
package tech.ghemotoc.ui.data

import androidx.compose.runtime.staticCompositionLocalOf
import tech.ghemotoc.data.GhemotocBackend

/**
 * The backend for the screens below it. A screen drawn without a frame (a preview, for example)
 * fails loudly instead of calling nothing silently; previews provide GhemotocBackend.forTesting(...).
 */
val LocalGhemotocBackend = staticCompositionLocalOf<GhemotocBackend> {
    error("No GhemotocBackend: draw shared screens inside the Android or iPhone frame.")
}
