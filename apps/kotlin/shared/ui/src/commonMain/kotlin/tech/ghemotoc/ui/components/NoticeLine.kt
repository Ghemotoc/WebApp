/*
 * One line at the foot of a page when a change didn't go through (APPS-HUB-2; its own file since
 * the writer's page has one too, APPS-HUB-6).
 * Who calls it: the story screens and the writer's page.
 * What it calls next: Material 3's snackbar, which screen readers read out.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier

/**
 * The line.
 *
 * @param words what went wrong, or null for nothing.
 * @param onShown the line has gone again.
 */
@Composable
fun NoticeLine(words: String?, onShown: () -> Unit, modifier: Modifier = Modifier) {
    val host = remember { SnackbarHostState() }
    LaunchedEffect(words) {
        if (words != null) {
            host.showSnackbar(words)
            onShown()
        }
    }
    SnackbarHost(host, modifier.windowInsetsPadding(WindowInsets.safeDrawing))
}
