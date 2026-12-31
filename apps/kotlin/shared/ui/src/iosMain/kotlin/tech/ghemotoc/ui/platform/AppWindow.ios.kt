/*
 * The size of the whole window on an iPad (S1-E16-33), with Apple's menu in it.
 * Who calls it: hasRoomForColumn(), through the expect function in commonMain.
 * What it calls next: the UIWindow the screen stands in.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import androidx.compose.ui.uikit.LocalUIViewController
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.cinterop.useContents
import tech.ghemotoc.ui.components.windowSize

/** Apple's own window; the screen's place until it stands in one. */
@OptIn(ExperimentalForeignApi::class)
@Composable
actual fun appWindowSize(): DpSize {
    // Read first, so the answer is asked again whenever the window or the menu changes size.
    val place = windowSize()
    val window = LocalUIViewController.current.view.window ?: return place
    return window.bounds.useContents { DpSize(size.width.dp, size.height.dp) }
}
