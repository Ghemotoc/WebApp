/*
 * Android's back gesture and button within one screen (S1-E16-21).
 * Who calls it: PaperPage, through the expect function in commonMain.
 * What it calls next: the activity's own list of who answers Back; the newest one wins.
 */
package tech.ghemotoc.ui.platform

import androidx.activity.compose.BackHandler
import androidx.compose.runtime.Composable

/** Takes the next Back. */
@Composable
actual fun OnSystemBack(onBack: () -> Unit) = BackHandler(onBack = onBack)
