/*
 * A window over the whole screen on an iPhone or iPad (S1-E16-92), as Compose makes it.
 * Who calls it: FullWindowPage and CookView, through the expect function in commonMain.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties

@Composable
internal actual fun FullWindow(onBack: () -> Unit, content: @Composable () -> Unit) =
    Dialog(onBack, DialogProperties(usePlatformDefaultWidth = false), content)
