/*
 * The size of the app's whole window (S1-E16-33).
 * Who calls it: hasRoomForColumn() in SideColumn.kt.
 * What it calls next: androidMain and iosMain, one answer per platform.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import androidx.compose.ui.unit.DpSize

/**
 * The window with everything in it. On an iPad a shared screen knows only its own place, without
 * Apple's menu, so opening that menu would make the window look narrower than it is.
 */
@Composable
expect fun appWindowSize(): DpSize
