/*
 * How the window's size changes the layout: a menu at the side instead of the bar at the foot, and a
 * story's cover beside its title (APPS-HUB-7; S1-E16-18g). Every page is one column in the middle.
 * Who calls it: the Android frame for the menu; the bars, the windows, a story's head and SidePanel.
 * What it calls next: nothing.
 *
 * The rules look at the window, never at the device (Robert, 16 Dec 2026): half a tablet's screen
 * is laid out like a phone.
 */
package tech.ghemotoc.ui.components

import androidx.compose.runtime.Composable
import androidx.compose.runtime.compositionLocalOf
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

/** True when the app's pages stand in a menu at the side. */
fun hasSideMenu(window: DpSize): Boolean = window.width >= SideMenuWidth && window.height >= SideMenuHeight

/** True when that menu has room to stand open, with names beside its icons. */
fun canOpenSideMenu(window: DpSize): Boolean = hasSideMenu(window) && window.width >= GhemotocFixed.openMenuFromWidth

/** True when a story's cover stands beside its title, also on a phone held sideways. */
fun hasHeadBeside(window: DpSize): Boolean = window.width >= GhemotocFixed.headBesideFromWidth

/** The size of the panel that is being drawn beside a page, or null on the page itself. */
internal val LocalPanelSize = compositionLocalOf<DpSize?> { null }

/** The window's size now; it changes when the phone turns or a foldable opens. In a side panel it is the panel's. */
@Composable
fun windowSize(): DpSize {
    LocalPanelSize.current?.let { return it }
    val pixels = LocalWindowInfo.current.containerSize
    return with(LocalDensity.current) { DpSize(pixels.width.toDp(), pixels.height.toDp()) }
}

/**
 * The color behind a title or a top bar: the lilac of the status bar on a phone. Beside a menu it is
 * the page's own white, because there the lilac belongs to the menu.
 */
@Composable
internal fun plainBarColour(): Color =
    if (hasSideMenu(windowSize())) GhemotocTokens.colors.paper else GhemotocTokens.colors.navGlass
