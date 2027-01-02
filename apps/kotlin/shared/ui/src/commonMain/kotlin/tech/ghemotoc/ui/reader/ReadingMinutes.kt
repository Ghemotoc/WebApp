/*
 * Counts the minutes somebody reads a chapter, for the reading days in Library (S1-E16-78; the
 * website's useReadingMinutes.ts and activeReading.ts).
 * Who calls it: ReaderScreen, while a member has a chapter's text open.
 * What it calls next: my_reading_habit(), to see that reading days are on, and add_reading_minute().
 * Only "one more minute today" is sent, never which story or chapter.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.runtime.Composable
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Modifier
import androidx.compose.ui.input.pointer.PointerEventPass
import androidx.compose.ui.input.pointer.pointerInput
import androidx.lifecycle.compose.LifecycleResumeEffect
import kotlin.time.Duration.Companion.minutes
import kotlin.time.TimeSource
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.serialization.builtins.nullable
import tech.ghemotoc.core.database.AddReadingMinuteRpc
import tech.ghemotoc.core.database.MyReadingHabitRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.ui.library.ReadingHabitAnswer

/** How often a minute is counted. */
private val EVERY = 1.minutes

/** How long after the last touch or scroll the reader still counts as reading, as on the website. */
private val STILL_READING = 2.minutes

/** The minutes of one open chapter. @param clock measures the time since the last touch. */
class ReadingMinutes(private val calls: DatabaseCalls, private val clock: TimeSource = TimeSource.Monotonic) {
    private var lastTouch = clock.markNow()

    /** The reader touched or scrolled the page. */
    fun touched() {
        lastTouch = clock.markNow()
    }

    /**
     * Counts a minute at a time until it is cancelled, or until the database says that reading days
     * are off: somebody who never turned them on sends no minute at all. A minute that couldn't be
     * sent is lost; that is no reason to trouble the reader.
     */
    suspend fun count() {
        // Opening the chapter, or coming back to it, counts as being there.
        touched()
        var isOn = false
        while (true) {
            delay(EVERY)
            if (lastTouch.elapsedNow() > STILL_READING) continue
            if (!isOn) {
                val answer = calls.call(MyReadingHabitRpc.NAME, null, ReadingHabitAnswer.serializer().nullable)
                // Without an answer, the next minute asks again.
                if (answer !is DataResult.Success) continue
                if (answer.value == null) return
                isOn = true
            }
            calls.call(AddReadingMinuteRpc.NAME, null, AddReadingMinuteRpc.result)
        }
    }
}

/** Counts while the page is in view; in the background it stops. */
@Composable
internal fun CountReading(minutes: ReadingMinutes) {
    val scope = rememberCoroutineScope()
    LifecycleResumeEffect(minutes) {
        val counting = scope.launch { minutes.count() }
        onPauseOrDispose { counting.cancel() }
    }
}

/** Notes each touch and leaves it for the page: nothing is taken from a tap or a scroll. */
internal fun Modifier.noteTouches(minutes: ReadingMinutes): Modifier = pointerInput(minutes) {
    awaitPointerEventScope {
        while (true) {
            awaitPointerEvent(PointerEventPass.Initial)
            minutes.touched()
        }
    }
}
