/*
 * A screen that takes the whole phone only for a while (S1-E16-28).
 * Who calls it: SeriesScreen, for a new series and for the steps of adding a book; the series page
 * itself keeps the tab bar.
 * Who provides it: the Android frame (PhoneFrame) and the iPhone bridge, which hide their tab bar.
 *
 * A screen that always takes the whole phone says so in AppRoute.isFullScreen instead.
 */
package tech.ghemotoc.ui.navigation

import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.staticCompositionLocalOf

/** Tells the frame that a screen starts (true) or stops (false) taking the whole phone. */
val LocalWholeScreen = staticCompositionLocalOf<(AppRoute, Boolean) -> Unit> { { _, _ -> } }

/** Hides the tab bar under [route] for as long as this is on the screen. */
@Composable
internal fun TakesWholeScreen(route: AppRoute) {
    val tellFrame = LocalWholeScreen.current
    DisposableEffect(route, tellFrame) {
        tellFrame(route, true)
        onDispose { tellFrame(route, false) }
    }
}
