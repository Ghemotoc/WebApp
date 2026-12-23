/*
 * The phone's own Back, for a screen with steps inside it (S1-E16-21).
 * Who calls it: PaperPage, when a step has a step before it.
 * What it calls next: Android's back gesture and button. An iPhone has neither: its Back button
 * belongs to Apple's bar and always leaves the whole screen, so nothing happens there.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable

/** Runs [onBack] in place of leaving the screen, for as long as it is on the page. */
@Composable
expect fun OnSystemBack(onBack: () -> Unit)
