/*
 * The notification someone pressed, until the app has opened its page (S1-E16-42).
 * Who calls it: MainActivity puts it in; PhoneFrame takes it out.
 * What it calls next: routeForNotification() in :shared:ui.
 *
 * Another app can send the same values to this activity. They are only an ID that is looked up
 * among the member's own notifications, so nothing else can be opened with them.
 */
package tech.ghemotoc.android.notifying

import android.content.Intent
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.text.intl.Locale
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.launch
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppNavigator
import tech.ghemotoc.ui.notifying.routeForNotification

/** The names the server gives the two values (S1-E16-42a). */
internal const val NOTE_ID = "notification_id"
internal const val NOTE_KIND = "kind"
private const val SEVERAL = "several"

/** @property isSeveral the message was about more than one note. */
internal data class PressedNotification(val noteId: String, val isSeveral: Boolean)

/** The last one pressed, or null once it is open. */
internal object PressedNotifications {
    val waiting = MutableStateFlow<PressedNotification?>(null)

    /** Takes the pressed notification out of the [intent] the app was opened with, if it has one. */
    fun readFrom(intent: Intent?) {
        // Opened again from the list of recent apps, Android hands over the old press once more.
        if (intent == null || intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        val noteId = intent.getStringExtra(NOTE_ID) ?: return
        waiting.value = PressedNotification(noteId, intent.getStringExtra(NOTE_KIND) == SEVERAL)
    }
}

/** Opens the page of a pressed notification. @param navigator opens it on top of the page in sight. */
@Composable
internal fun OpenPressedNotification(navigator: AppNavigator) {
    val backend = LocalGhemotocBackend.current
    val language = Locale.current.language
    val scope = rememberCoroutineScope()
    val pressed by PressedNotifications.waiting.collectAsStateWithLifecycle()
    LaunchedEffect(pressed) {
        val now = pressed ?: return@LaunchedEffect
        PressedNotifications.waiting.compareAndSet(now, null)
        // In the frame's own scope: taking the press out ends this effect.
        scope.launch { routeForNotification(backend, now.noteId, now.isSeveral, language)?.let(navigator::open) }
    }
}
