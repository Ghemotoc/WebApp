/*
 * What the writer picks before a chapter goes out: now or later, the day and time, the last-chapter
 * mark and whether followers hear (S1-E16-14; the website's useDraftChoices in PublishPanel.tsx).
 * Who calls it: PublishWindow.
 * What it calls next: ScheduleTime in shared/data, for the moment the picks mean.
 */
package tech.ghemotoc.ui.write

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.listSaver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import tech.ghemotoc.core.rules.CalendarDay
import tech.ghemotoc.data.ChapterStanding
import tech.ghemotoc.data.PickedTime
import tech.ghemotoc.data.PublishStep
import tech.ghemotoc.data.firstPickedTime
import tech.ghemotoc.data.momentOf
import kotlin.time.Clock
import kotlin.time.Instant

/**
 * The picks, which stay while the phone turns.
 *
 * @param time the day and time it opens on.
 */
internal class PublishChoices(isLater: Boolean, time: PickedTime, pickedLast: Boolean?, tellsFollowers: Boolean) {
    /** Later instead of now. */
    var isLater by mutableStateOf(isLater)

    /** When, on the phone's own clock. */
    var time by mutableStateOf(time)

    /** The last-chapter switch, or null until the writer touches it. */
    var pickedLast by mutableStateOf(pickedLast)

    /** Followers get a notification. */
    var tellsFollowers by mutableStateOf(tellsFollowers)

    /** Whether it ends the story; a translation starts with what its original has. */
    fun isLast(chapter: ChapterStanding): Boolean {
        val mark = chapter.last ?: return false
        return mark.canMark && (pickedLast ?: mark.originalIsLast)
    }

    /** What the main button does. A time no clock has is sent as one long past, which the database refuses. */
    fun step(chapter: ChapterStanding): PublishStep {
        if (!isLater) return PublishStep.Publish(isLast(chapter), tellsFollowers)
        return PublishStep.Schedule(momentOf(time) ?: Instant.DISTANT_PAST, isLast(chapter), tellsFollowers)
    }

    companion object {
        /** Keeps the picks as plain values. */
        val Keeper: Saver<PublishChoices, Any> = listSaver(
            save = {
                val day = it.time.day
                listOf(it.isLater, day.year, day.month, day.day, it.time.hour, it.time.minute, it.pickedLast, it.tellsFollowers)
            },
            restore = { kept ->
                val (year, month, day, hour, minute) = kept.subList(1, 6).map { it as Int }
                PublishChoices(
                    kept[0] as Boolean,
                    PickedTime(CalendarDay(year, month, day), hour, minute),
                    kept[6] as Boolean?,
                    kept[7] as Boolean,
                )
            },
        )
    }
}

/** Now, tomorrow at 18:00 for later, and followers hear. */
@Composable
internal fun rememberPublishChoices(): PublishChoices = rememberSaveable(saver = PublishChoices.Keeper) {
    PublishChoices(isLater = false, firstPickedTime(Clock.System.now()), pickedLast = null, tellsFollowers = true)
}
