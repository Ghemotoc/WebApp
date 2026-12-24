/*
 * An iPhone has no Back of its own within a screen (S1-E16-21), so there is nothing to answer.
 * Who calls it: PaperPage, through the expect function in commonMain.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable

/** Does nothing. */
@Composable
actual fun OnSystemBack(onBack: () -> Unit) = Unit
