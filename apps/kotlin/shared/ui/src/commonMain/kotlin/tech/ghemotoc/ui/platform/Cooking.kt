/*
 * What Cook view asks of the phone: a screen that stays on and a sound when a timer ends (S1-E16-26).
 * Who calls it: CookView and RunTimers.
 * What it calls next: androidMain and iosMain.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable

/** Keeps the screen on for as long as this is part of the page. */
@Composable
expect fun KeepScreenOn()

/** One short sound for the end of a timer; it needs no permission. */
@Composable
expect fun rememberTimerSound(): () -> Unit
