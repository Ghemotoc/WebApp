/*
 * A window over the whole screen (S1-E16-92).
 * Who calls it: FullWindowPage and CookView.
 * What it calls next: androidMain and iosMain, because only Android lets a dialog reach under the clock
 * and the keyboard.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable

/**
 * The window. On Android its content covers the whole screen and keeps clear of the clock, the buttons
 * and the keyboard itself (WindowInsets.safeDrawing).
 *
 * @param onBack what Android's Back, or a tap beside the content, does.
 */
@Composable
internal expect fun FullWindow(onBack: () -> Unit, content: @Composable () -> Unit)
