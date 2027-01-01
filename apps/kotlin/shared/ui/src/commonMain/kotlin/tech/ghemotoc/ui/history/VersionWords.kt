/*
 * The words around an earlier version of a chapter (S1-E16-40; boards D20 and D20b).
 * Who calls it: ChapterHistoryScreen, and the editor for "The … version is back in the draft".
 * What it calls next: DeviceDay.kt for the phone's own clock.
 */
package tech.ghemotoc.ui.history

import androidx.compose.runtime.Composable
import kotlin.time.Clock
import kotlin.time.Duration.Companion.days
import kotlin.time.Instant
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.RestoreAnswer
import tech.ghemotoc.data.VersionReason
import tech.ghemotoc.data.clockTime
import tech.ghemotoc.data.dayOf
import tech.ghemotoc.ui.components.dayAndMonth
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__publishing__at
import tech.ghemotoc.ui.resources.editor__history__problems__conflict
import tech.ghemotoc.ui.resources.editor__history__problems__failed
import tech.ghemotoc.ui.resources.editor__history__problems__noBoxes
import tech.ghemotoc.ui.resources.editor__history__problems__notActive
import tech.ghemotoc.ui.resources.editor__history__problems__notFound
import tech.ghemotoc.ui.resources.editor__history__problems__notSaved
import tech.ghemotoc.ui.resources.editor__history__reasons__edited
import tech.ghemotoc.ui.resources.editor__history__reasons__published
import tech.ghemotoc.ui.resources.editor__history__reasons__restored
import tech.ghemotoc.ui.resources.notifications__days__today
import tech.ghemotoc.ui.resources.notifications__days__yesterday

/** "Today, 13:40" for the start of a row; "1 December, 18:00" for an older one. Empty for a date the app can't read. */
@Composable
internal fun versionMoment(keptAt: String): String {
    val moment = Instant.parseOrNull(keptAt) ?: return ""
    val now = Clock.System.now()
    val dayName = when (dayOf(moment)) {
        dayOf(now) -> Res.string.notifications__days__today
        dayOf(now - 1.days) -> Res.string.notifications__days__yesterday
        else -> return versionDate(keptAt)
    }
    return stringResource(Res.string.appWrite__publishing__at, stringResource(dayName), clockTime(moment))
}

/** "28 December, 13:40", with the year when it isn't this one: how a sentence names a version. */
@Composable
internal fun versionDate(keptAt: String): String {
    val moment = Instant.parseOrNull(keptAt) ?: return ""
    val day = dayOf(moment)
    val isThisYear = day.year == dayOf(Clock.System.now()).year
    return stringResource(Res.string.appWrite__publishing__at, if (isThisYear) dayAndMonth(day) else longDate(day), clockTime(moment))
}

/** What the version was kept for; null for the ones the app keeps by itself, which are most of them. */
internal val VersionReason.word: StringResource?
    get() = when (this) {
        VersionReason.Autosave -> null
        VersionReason.Published -> Res.string.editor__history__reasons__published
        VersionReason.Edited -> Res.string.editor__history__reasons__edited
        VersionReason.Restored -> Res.string.editor__history__reasons__restored
    }

/** Why a version didn't come back; null when it did. */
internal val RestoreAnswer.problem: StringResource?
    get() = when (this) {
        is RestoreAnswer.Restored -> null
        RestoreAnswer.Conflict -> Res.string.editor__history__problems__conflict
        RestoreAnswer.NotActive -> Res.string.editor__history__problems__notActive
        RestoreAnswer.NotFound -> Res.string.editor__history__problems__notFound
        RestoreAnswer.NoFields -> Res.string.editor__history__problems__noBoxes
        RestoreAnswer.NotSaved -> Res.string.editor__history__problems__notSaved
        RestoreAnswer.Failed -> Res.string.editor__history__problems__failed
    }
