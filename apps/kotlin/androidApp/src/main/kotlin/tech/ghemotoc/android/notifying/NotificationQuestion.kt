/*
 * Android 13's own question "Allow notifications?" (S1-E16-42).
 * Who calls it: GooglePhoneAddress, after the member pressed Turn on. Never before.
 * What it calls next: the window of Android that MainActivity registered.
 */
package tech.ghemotoc.android.notifying

import android.Manifest
import androidx.activity.result.ActivityResultLauncher
import kotlinx.coroutines.CompletableDeferred

/** One for the whole app, because turning the phone while the question is open makes a new activity. */
internal class NotificationQuestion {
    private var window: ActivityResultLauncher<String>? = null
    private var waiting: CompletableDeferred<Boolean>? = null

    /** The activity now in front can ask. */
    fun askThrough(window: ActivityResultLauncher<String>) {
        this.window = window
    }

    /** The person answered. */
    fun answered(isAllowed: Boolean) {
        waiting?.complete(isAllowed)
        waiting = null
    }

    /** Asks and waits. An older question that never got its answer counts as a no. */
    suspend fun ask(): Boolean {
        val asked = window ?: return false
        waiting?.complete(false)
        val answer = CompletableDeferred<Boolean>()
        waiting = answer
        asked.launch(Manifest.permission.POST_NOTIFICATIONS)
        return answer.await()
    }
}
