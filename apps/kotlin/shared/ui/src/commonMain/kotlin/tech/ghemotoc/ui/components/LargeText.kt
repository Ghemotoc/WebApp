/*
 * Says when text is so large that things stop fitting side by side (S1-E16-17a).
 * Who calls it: the rows, section titles and shelves, which then stand under each other.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.components

import androidx.compose.runtime.Composable
import androidx.compose.ui.platform.LocalDensity

/** From 130% of the normal size (Sasha's rules, 23 Dec 2026). */
private const val LARGE_TEXT = 1.3f

/** True when the reader picked large text in the phone's settings. */
@Composable
internal fun hasLargeText(): Boolean = LocalDensity.current.fontScale >= LARGE_TEXT
