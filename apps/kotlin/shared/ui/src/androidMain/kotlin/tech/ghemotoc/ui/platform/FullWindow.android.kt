/*
 * A window over the whole screen on Android (S1-E16-92).
 * Who calls it: FullWindowPage and CookView, through the expect function in commonMain.
 * What it calls next: nothing.
 *
 * Left to itself, Android pushes the whole window up for the keyboard, so its title goes off the screen
 * and its buttons stay behind the keys. This window learns where the keyboard is and makes room instead.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import androidx.compose.ui.window.DialogWindowProvider
import androidx.core.view.WindowCompat

@Composable
internal actual fun FullWindow(onBack: () -> Unit, content: @Composable () -> Unit) =
    Dialog(onBack, DialogProperties(usePlatformDefaultWidth = false, decorFitsSystemWindows = false)) {
        ClockOnPaper()
        content()
    }

/** A dark clock on the window's white paper and a light one at night, as on the pages. */
@Composable
private fun ClockOnPaper() {
    val view = LocalView.current
    // A picture test has no window of its own.
    val window = (view.parent as? DialogWindowProvider)?.window ?: return
    val isNight = isSystemInDarkTheme()
    LaunchedEffect(window, view, isNight) {
        WindowCompat.getInsetsController(window, view).apply {
            isAppearanceLightStatusBars = !isNight
            isAppearanceLightNavigationBars = !isNight
        }
    }
}
