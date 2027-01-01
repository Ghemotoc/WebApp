/*
 * The color behind the Android system bars (APPS-ANDROID-3; white since S1-E16-51, Robert, 1 Jan 2027).
 * Who calls it: PhoneFrame, around everything it draws.
 * What it calls next: nothing; it paints the status bar, the three-button (or gesture) bar and,
 * with the phone sideways, the side the buttons move to.
 *
 * Why it is needed: the app draws edge to edge (MainActivity), so Android's bars are see-through
 * and show whatever the app paints under them. Without this the buttons would sit on whatever scrolls
 * under them. The color is the page's own, the same as the bars beside them.
 * The reader takes its paper instead, behind the clock and the buttons (board B05), and a page with a
 * colored head takes that color behind the clock alone (board B01).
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
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalView
import androidx.core.view.WindowCompat
import tech.ghemotoc.ui.navigation.ClockStrip
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * Draws [content], then paints a strip of the bar colour exactly where each system bar sits.
 * The strips go on top, but nothing of the content is under them: the frame keeps every screen
 * inside the safe area (WindowInsets.safeDrawing), so they only cover empty space.
 *
 * @param clockStrip the open page's own color behind the system bars, or null for the page's.
 * @param content the frame: bottom bar and screens.
 */
@Composable
fun SystemBarBackdrop(clockStrip: ClockStrip?, content: @Composable () -> Unit) {
    val page = GhemotocTokens.colors.paper
    val footStrip = clockStrip?.takeIf { it.reachesTheFoot }
    val clockColour = clockStrip?.colour ?: page
    val footColour = footStrip?.colour ?: page
    val isNight = isSystemInDarkTheme()
    BarIcons(isClockDark = clockStrip?.isDark ?: isNight, isFootDark = footStrip?.isDark ?: isNight)
    Box(modifier = Modifier.fillMaxSize()) {
        // Step 1: the app itself.
        content()

        // Step 2: the status bar at the top (clock, battery), in every orientation.
        BarStrip(Modifier.align(Alignment.TopCenter).fillMaxWidth().windowInsetsTopHeight(WindowInsets.statusBars), clockColour)

        // Step 3: the navigation bar at the bottom (upright phone)...
        BarStrip(Modifier.align(Alignment.BottomCenter).fillMaxWidth().windowInsetsBottomHeight(WindowInsets.navigationBars), footColour)

        // Step 4: ...or at either side, where Android puts the three buttons when the phone lies sideways.
        // Each strip is zero wide when the bar is not on its side, so only one ever shows.
        BarStrip(Modifier.align(Alignment.CenterStart).fillMaxHeight().windowInsetsStartWidth(WindowInsets.navigationBars), footColour)
        BarStrip(Modifier.align(Alignment.CenterEnd).fillMaxHeight().windowInsetsEndWidth(WindowInsets.navigationBars), footColour)
    }
}

/** A light clock and light buttons on dark strips, and dark ones on light strips. */
@Composable
private fun BarIcons(isClockDark: Boolean, isFootDark: Boolean) {
    // A preview and a picture test have no window of their own.
    val window = LocalActivity.current?.window ?: return
    val view = LocalView.current
    LaunchedEffect(window, view, isClockDark, isFootDark) {
        WindowCompat.getInsetsController(window, view).apply {
            isAppearanceLightStatusBars = !isClockDark
            isAppearanceLightNavigationBars = !isFootDark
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
