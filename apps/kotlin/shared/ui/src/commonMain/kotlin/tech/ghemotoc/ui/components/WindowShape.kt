/*
 * How the window's size changes the layout: a side menu instead of the bottom bar, and two columns
 * (APPS-HUB-7; the "Every size" boards of the Android canvas).
 * Who calls it: the Android frame for the side menu; TwoColumnPage and the bars.
 * What it calls next: nothing.
 *
 * The rules look at the window, never at the device (Robert, 16 Dec 2026): half a tablet's screen
 * is laid out like a phone, and a phone held sideways has room for two columns.
 */
package tech.ghemotoc.ui.components

import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalWindowInfo
import androidx.compose.ui.unit.DpSize
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocTokens

/** From here a side menu leaves enough width for the page (Material's medium window). */
private val SideMenuWidth = GhemotocFixed.sideMenuFromWidth

/** Lower than this, a phone held sideways, a side menu's items would not fit. */
private val SideMenuHeight = GhemotocFixed.sideMenuFromHeight

/** From here two columns are each about as wide as a small phone, side menu included. */
private val TwoColumnsWidth = GhemotocFixed.twoColumnsFromWidth

/** An upright window keeps one long column; a square one, an open foldable, splits. */
private const val UPRIGHT_RATIO = 0.8f

/** True when the tabs stand in a menu at the side. */
fun hasSideMenu(window: DpSize): Boolean = window.width >= SideMenuWidth && window.height >= SideMenuHeight

/** True when a page's head and its lists stand side by side. */
fun hasTwoColumns(window: DpSize): Boolean =
    window.width >= TwoColumnsWidth && window.width > window.height * UPRIGHT_RATIO

/** The window's size now; it changes when the phone turns or a foldable opens. */
@Composable
fun windowSize(): DpSize {
    val pixels = LocalWindowInfo.current.containerSize
    return with(LocalDensity.current) { DpSize(pixels.width.toDp(), pixels.height.toDp()) }
}

/**
 * The colour behind a title or a top bar: the lilac of the status bar on a phone. A wide window
 * takes the page's own white, because the page is a panel there, or the title tops one column only.
 */
@Composable
internal fun plainBarColour(): Color {
    val window = windowSize()
    val isWide = hasSideMenu(window) || hasTwoColumns(window)
    return if (isWide) GhemotocTokens.colors.paper else GhemotocTokens.colors.navGlass
}

/** The bar over a page with a coloured head; in two columns the colour stays with the head. */
@Composable
internal fun headBarColour(head: Color): Color = if (hasTwoColumns(windowSize())) GhemotocTokens.colors.paper else head
