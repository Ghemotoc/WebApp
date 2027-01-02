/*
 * Closes a test's page so that the next test's page can start (S1-E16-80).
 * Who calls it: every test that draws a page of its own. What it calls next: Robolectric's clock.
 */
package tech.ghemotoc.android.components

import android.os.Looper
import androidx.activity.ComponentActivity
import java.time.Duration
import org.robolectric.Shadows.shadowOf
import org.robolectric.android.controller.ActivityController

/** Long enough for what the page still planned to draw. */
private val LAST_DRAWINGS = Duration.ofSeconds(1)

/**
 * Closes the page and lets it finish what it had planned. Compose has one queue for the whole test run: a page
 * that leaves something in it makes the queue wait for ever, and then no later page reacts to anything.
 */
internal fun ActivityController<ComponentActivity>.closeForGood() {
    close()
    shadowOf(Looper.getMainLooper()).idleFor(LAST_DRAWINGS)
}
