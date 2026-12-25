/*
 * The phone, its system and the app's version in one line, for a bug report (S1-E16-22; board X33).
 * Who calls it: the Report a bug window, which shows the line and sends it only while its switch is on.
 * What it calls next: androidMain and iosMain. Nothing here tells one phone of a kind from another
 * (CLAUDE.md rule 12).
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable

/** "Pixel 9 · Android 16 · ghemotoc 1.0.2". */
@Composable
expect fun rememberDeviceSummary(): String
