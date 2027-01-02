/*
 * Asks for a page's content again while somebody looks at it (S1-E16-23; its own file since S1-E16-24).
 * Who calls it: the Inbox, a chat, the pages of the forums and spaces, a writer's page, and
 * AccountClosingGate for the whole app.
 * What it calls next: whatever the page passes, usually its loader's quiet refresh.
 */
package tech.ghemotoc.ui.state

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.rememberUpdatedState
import androidx.lifecycle.compose.LifecycleResumeEffect
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/**
 * Runs [refresh] on every return to the page, and again while it stays in view.
 *
 * @param key what is refreshed.
 */
@Composable
internal fun RepeatWhileInView(key: Any, everyMillis: Long, refresh: () -> Unit) {
    val scope = rememberCoroutineScope()
    val latest by rememberUpdatedState(refresh)
    LifecycleResumeEffect(key) {
        val repeating = scope.launch {
            while (true) {
                latest()
                delay(everyMillis)
            }
        }
        onPauseOrDispose { repeating.cancel() }
    }
}
