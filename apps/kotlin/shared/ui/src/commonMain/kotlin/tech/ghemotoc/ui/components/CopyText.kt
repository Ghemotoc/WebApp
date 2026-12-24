/*
 * Puts a text on the phone's clipboard (S1-E16-13, S1-E16-14).
 * Who calls it: CompareVersions for a whole text, the menu of a chapter for its link.
 * What it calls next: Compose's clipboard.
 */
package tech.ghemotoc.ui.components

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.platform.LocalClipboardManager
import androidx.compose.ui.text.AnnotatedString

/**
 * Copies a text. The newer clipboard has no plain text in shared code yet, so this uses the older one.
 *
 * @return a function that copies the text it is given.
 */
@Suppress("DEPRECATION")
@Composable
internal fun rememberCopyText(): (String) -> Unit {
    val clipboard = LocalClipboardManager.current
    return remember(clipboard) { { text -> clipboard.setText(AnnotatedString(text)) } }
}
