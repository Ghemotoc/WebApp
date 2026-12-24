/*
 * Opens the phone's email app, so a link we sent is one tap away (S1-E16-21; board X04).
 * Who calls it: the pages that say an email is on its way.
 * What it calls next: androidMain and iosMain.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable

/** What opens the email app's inbox, or null when the phone has no email app to open. */
@Composable
expect fun rememberOpenEmailApp(): (() -> Unit)?
