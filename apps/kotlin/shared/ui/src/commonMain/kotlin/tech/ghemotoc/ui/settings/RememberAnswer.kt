/*
 * A small fact a settings row shows, such as how many accounts are blocked (S1-E16-22).
 * Who calls it: the pages of Settings.
 * What it calls next: the read it is given.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.lifecycle.compose.LifecycleResumeEffect
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataResult

/**
 * What [read] answers, read again each time the page comes back into view, so a change made on
 * another page shows. Null until the first answer, and after a failure: the row then stands without
 * its fact, because the way to the page matters more.
 */
@Composable
internal fun <T : Any> rememberAnswer(read: suspend () -> DataResult<T>): T? {
    var answer by remember { mutableStateOf<T?>(null) }
    val scope = rememberCoroutineScope()
    LifecycleResumeEffect(Unit) {
        val reading = scope.launch {
            val result = read()
            if (result is DataResult.Success) answer = result.value
        }
        onPauseOrDispose { reading.cancel() }
    }
    return answer
}
