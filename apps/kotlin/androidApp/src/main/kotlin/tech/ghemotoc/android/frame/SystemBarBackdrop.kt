/*
 * The colour behind the Android system bars (APPS-ANDROID-3; Android design canvas rules,
 * Robert, 4 Dec 2026: "status + button bar light plum everywhere, sheets too").
 * Who calls it: PhoneFrame, around everything it draws.
 * What it calls next: nothing; it paints the status bar, the three-button (or gesture) bar and,
 * with the phone sideways, the side the buttons move to, in the generated nav bar colour.
 *
 * Why it is needed: the app draws edge to edge (MainActivity), so Android's bars are see-through
 * and show whatever the app paints under them. Without this the status bar would show the white
 * page and the buttons would sit on whatever screen is open. The colour is Material's
 * surfaceContainer, which GhemotocTheme fills with the website's matte lilac bar (--nav-glass:
 * #F6F1FB by day, #141416 at night), the same colour as the bottom bar, so bar and buttons read as one.
 * Only the reader takes its page colour instead, behind the clock and the buttons (canvas rule;
 * board B05): it has no bottom bar, and a lilac strip under a night page is the brightest thing on it.
 */
package tech.ghemotoc.android.frame

import androidx.activity.compose.LocalActivity
import androidx.compose.foundation.background
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.statusBars
import androidx.compose.foundation.layout.windowInsetsBottomHeight
import androidx.compose.foundation.layout.windowInsetsEndWidth
import androidx.compose.foundation.layout.windowInsetsStartWidth
import androidx.compose.foundation.layout.windowInsetsTopHeight
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalView
import androidx.core.view.WindowCompat
import tech.ghemotoc.ui.navigation.ClockStrip

/**
 * Draws [content], then paints a strip of the bar colour exactly where each system bar sits.
 * The strips go on top, but nothing of the content is under them: the frame keeps every screen
 * inside the safe area (WindowInsets.safeDrawing), so they only cover empty space.
 *
 * @param clockStrip the open page's own color behind the system bars, or null for the bar color.
 * @param content the frame: bottom bar and screens.
 */
@Composable
fun SystemBarBackdrop(clockStrip: ClockStrip?, content: @Composable () -> Unit) {
    val barColour = clockStrip?.colour ?: MaterialTheme.colorScheme.surfaceContainer
    BarIcons(clockStrip?.isDark ?: isSystemInDarkTheme())
    Box(modifier = Modifier.fillMaxSize()) {
        // Step 1: the app itself.
        content()

        // Step 2: the status bar at the top (clock, battery), in every orientation.
        BarStrip(Modifier.align(Alignment.TopCenter).fillMaxWidth().windowInsetsTopHeight(WindowInsets.statusBars), barColour)

        // Step 3: the navigation bar at the bottom (upright phone)...
        BarStrip(Modifier.align(Alignment.BottomCenter).fillMaxWidth().windowInsetsBottomHeight(WindowInsets.navigationBars), barColour)

        // Step 4: ...or at either side, where Android puts the three buttons when the phone lies sideways.
        // Each strip is zero wide when the bar is not on its side, so only one ever shows.
        BarStrip(Modifier.align(Alignment.CenterStart).fillMaxHeight().windowInsetsStartWidth(WindowInsets.navigationBars), barColour)
        BarStrip(Modifier.align(Alignment.CenterEnd).fillMaxHeight().windowInsetsEndWidth(WindowInsets.navigationBars), barColour)
    }
}

/** A light clock and light buttons on dark strips, and dark ones on light strips. */
@Composable
private fun BarIcons(isStripDark: Boolean) {
    // A preview and a picture test have no window of their own.
    val window = LocalActivity.current?.window ?: return
    val view = LocalView.current
    LaunchedEffect(window, view, isStripDark) {
        WindowCompat.getInsetsController(window, view).apply {
            isAppearanceLightStatusBars = !isStripDark
            isAppearanceLightNavigationBars = !isStripDark
        }
    }
}

/**
 * One painted strip; the modifier gives its place and size.
 *
 * @param modifier where the strip sits and how big it is.
 * @param colour the bar colour.
 */
@Composable
private fun BarStrip(modifier: Modifier, colour: Color) {
    Box(modifier = modifier.background(colour))
}
