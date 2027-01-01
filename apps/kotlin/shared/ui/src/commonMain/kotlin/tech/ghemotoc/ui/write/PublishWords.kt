/*
 * The words about when a chapter goes out and why it didn't (S1-E16-14).
 * Who calls it: PublishWindow, the editor's bar and the line under it, and the menu of a chapter.
 * What it calls next: the generated texts, most of them the website's own.
 */
package tech.ghemotoc.ui.write

import androidx.compose.runtime.Composable
import kotlin.time.Clock
import kotlin.time.Instant
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.rules.CalendarDay
import tech.ghemotoc.core.rules.groupedNumber
import tech.ghemotoc.data.ChapterChangeAnswer
import tech.ghemotoc.data.ChapterStage
import tech.ghemotoc.data.ChapterStanding
import tech.ghemotoc.data.PickedTime
import tech.ghemotoc.data.PublishProblem
import tech.ghemotoc.data.dayOf
import tech.ghemotoc.data.pickedTimeOf
import tech.ghemotoc.data.weekdayOf
import tech.ghemotoc.ui.components.keepingTogether
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__day__fri
import tech.ghemotoc.ui.resources.appLibrary__day__mon
import tech.ghemotoc.ui.resources.appLibrary__day__sat
import tech.ghemotoc.ui.resources.appLibrary__day__sun
import tech.ghemotoc.ui.resources.appLibrary__day__thu
import tech.ghemotoc.ui.resources.appLibrary__day__tue
import tech.ghemotoc.ui.resources.appLibrary__day__wed
import tech.ghemotoc.ui.resources.appWrite__note__published
import tech.ghemotoc.ui.resources.appWrite__publishing__at
import tech.ghemotoc.ui.resources.appWrite__publishing__tell
import tech.ghemotoc.ui.resources.appWrite__publishing__update
import tech.ghemotoc.ui.resources.appWrite__publishing__weekday
import tech.ghemotoc.ui.resources.editor__bar__publish
import tech.ghemotoc.ui.resources.editor__bar__schedule
import tech.ghemotoc.ui.resources.editor__publish__problems__adultNeeds18
import tech.ghemotoc.ui.resources.editor__publish__problems__badTime
import tech.ghemotoc.ui.resources.editor__publish__problems__empty
import tech.ghemotoc.ui.resources.editor__publish__problems__failed
import tech.ghemotoc.ui.resources.editor__publish__problems__notActive
import tech.ghemotoc.ui.resources.editor__publish__problems__notLast
import tech.ghemotoc.ui.resources.editor__publish__problems__notSaved
import tech.ghemotoc.ui.resources.editor__publish__problems__originalNotPublished
import tech.ghemotoc.ui.resources.editor__publish__published
import tech.ghemotoc.ui.resources.editor__publish__scheduledFor
import tech.ghemotoc.ui.resources.editor__publish__tellSwitch
import tech.ghemotoc.ui.resources.manageChapters__problems__failed
import tech.ghemotoc.ui.resources.manageChapters__problems__notActive
import tech.ghemotoc.ui.resources.manageChapters__problems__outOfDate
import tech.ghemotoc.ui.signin.monthNames
import tech.ghemotoc.ui.story.interfaceLanguage

/** The days of a week, Monday first, as weekdayOf() counts them. */
internal val weekdayNames = listOf(
    Res.string.appLibrary__day__mon,
    Res.string.appLibrary__day__tue,
    Res.string.appLibrary__day__wed,
    Res.string.appLibrary__day__thu,
    Res.string.appLibrary__day__fri,
    Res.string.appLibrary__day__sat,
    Res.string.appLibrary__day__sun,
)

/** "Friday, 11 December", with the year when it is another one than now. */
@Composable
internal fun pickedDayText(day: CalendarDay): String {
    val month = stringResource(monthNames[day.month - 1])
    val isThisYear = day.year == dayOf(Clock.System.now()).year
    val weekday = weekdayOf(day)?.let { stringResource(weekdayNames[it]) }.orEmpty()
    return stringResource(Res.string.appWrite__publishing__weekday, weekday, day.day.toString(), if (isThisYear) month else "$month ${day.year}")
        .keepingTogether(day, month)
}

/** "18:05"; Romanian and English both write a day with 24 hours here. */
internal fun clockText(time: PickedTime): String = "${time.hour.toString().padStart(2, '0')}:${time.minute.toString().padStart(2, '0')}"

/** "11 December 2026, 18:00", on the phone's own clock. */
@Composable
internal fun momentText(moment: Instant): String =
    stringResource(Res.string.appWrite__publishing__at, longDate(moment), clockText(pickedTimeOf(moment)))

/** "Scheduled for …", "Published …", or null for a chapter readers can't open. */
@Composable
internal fun standingText(chapter: ChapterStanding): String? {
    val scheduledFor = chapter.scheduledFor
    val publishedAt = chapter.lastPublishedAt
    return when {
        chapter.stage == ChapterStage.Scheduled && scheduledFor != null ->
            stringResource(Res.string.editor__publish__scheduledFor, momentText(scheduledFor))
        chapter.stage == ChapterStage.Published && publishedAt != null ->
            stringResource(Res.string.editor__publish__published, momentText(publishedAt))
        else -> null
    }
}

/**
 * The line at the top of the page being written: where the chapter stands, and what that means for
 * the words typed now.
 *
 * @param chapter null until its standing is read.
 * @param wasPublished what the chapter's own row said when it was opened.
 */
@Composable
internal fun lineOverTitle(chapter: ChapterStanding?, wasPublished: Boolean): String? {
    val standing = chapter?.let { standingText(it) }
    val isPublished = if (chapter == null) wasPublished else chapter.stage == ChapterStage.Published
    val note = if (isPublished) stringResource(Res.string.appWrite__note__published) else null
    return listOfNotNull(standing, note).joinToString(" ").ifEmpty { null }
}

/** What the button in the editor's bar says. */
internal fun publishWord(stage: ChapterStage?): StringResource = when (stage) {
    ChapterStage.Published -> Res.string.appWrite__publishing__update
    ChapterStage.Scheduled -> Res.string.editor__bar__schedule
    ChapterStage.Draft, ChapterStage.Unpublished, null -> Res.string.editor__bar__publish
}

/** "Tell 148 followers", or "Tell followers" when they couldn't be counted. */
@Composable
internal fun tellText(followers: Int?): String {
    if (followers == null) return stringResource(Res.string.editor__publish__tellSwitch)
    return pluralStringResource(Res.plurals.appWrite__publishing__tell, followers, groupedNumber(followers, interfaceLanguage()))
}

/** Why the chapter didn't go out. */
internal fun wordsFor(problem: PublishProblem): StringResource = when (problem) {
    PublishProblem.NotSaved -> Res.string.editor__publish__problems__notSaved
    PublishProblem.Empty -> Res.string.editor__publish__problems__empty
    PublishProblem.BadTime -> Res.string.editor__publish__problems__badTime
    PublishProblem.NotActive -> Res.string.editor__publish__problems__notActive
    PublishProblem.OriginalNotPublished -> Res.string.editor__publish__problems__originalNotPublished
    PublishProblem.NotLast -> Res.string.editor__publish__problems__notLast
    PublishProblem.AdultNeeds18 -> Res.string.editor__publish__problems__adultNeeds18
    // The page says what is still empty before the window opens, and never opens what only the website can change.
    PublishProblem.NotFilledIn, PublishProblem.OnTheWebsite, PublishProblem.Failed -> Res.string.editor__publish__problems__failed
}

/** Why the list of chapters didn't change, or null when it did. */
internal fun wordsFor(answer: ChapterChangeAnswer): StringResource? = when (answer) {
    ChapterChangeAnswer.Done -> null
    ChapterChangeAnswer.NotActive -> Res.string.manageChapters__problems__notActive
    ChapterChangeAnswer.OutOfDate -> Res.string.manageChapters__problems__outOfDate
    ChapterChangeAnswer.Failed -> Res.string.manageChapters__problems__failed
}
