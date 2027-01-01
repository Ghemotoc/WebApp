/*
 * The color behind the phone's clock while a text is open to read (board B05): the reader's own
 * paper goes up to the edge, with a clock that can be read on it.
 * Who calls it: ReadingPaperPage, for a chapter and for a writing guide.
 * Who provides it: the Android frame (PhoneFrame) and the iPhone bridge (RouteViewController), which
 * draw what is behind the clock. Android paints the strip behind its three buttons the same. Every
 * other screen has the page's color there; one with a colored head takes it behind the clock alone.
 */
package tech.ghemotoc.ui.navigation

import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.remember
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.luminance

/** Under this brightness a paper needs a light clock. */
private const val DARK_PAPER = 0.5f

/**
 * One page's color behind the clock.
 *
 * @property colour the page's own color.
 * @property reachesTheFoot the whole page is this paper, so the phone's own buttons stand on it too.
 *   False where only the head of a page has a color.
 */
class ClockStrip(val colour: Color, val reachesTheFoot: Boolean = true) {
    /** True for a dark page, which needs a light clock. */
    val isDark: Boolean get() = colour.luminance() < DARK_PAPER
}

/** Tells the frame that a page starts (true) or stops (false) having its own color behind the clock. */
val LocalClockStrip = staticCompositionLocalOf<(ClockStrip, Boolean) -> Unit> { { _, _ -> } }

/** Puts [colour] behind the clock for as long as this is on the screen. */
@Composable
internal fun TakesClockStrip(colour: Color, reachesTheFoot: Boolean = true) {
    val tellFrame = LocalClockStrip.current
    val strip = remember(colour, reachesTheFoot) { ClockStrip(colour, reachesTheFoot) }
    DisposableEffect(strip, tellFrame) {
        tellFrame(strip, true)
        onDispose { tellFrame(strip, false) }
    }
}
