/*
 * The window that puts a chapter out, schedules it, updates it or takes it back (S1-E16-14; boards
 * D06, X25 and X25b of 23 Dec 2026; the website's PublishPanel.tsx).
 * Who calls it: ChapterEditorScreen, from the button in its bar.
 * What it calls next: PublishActions, which the editor's view model carries out; DayPicker and
 * ClockPicker for a chapter that goes out later.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import kotlin.time.Clock
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ChapterPlace
import tech.ghemotoc.data.ChapterStage
import tech.ghemotoc.data.ChapterStanding
import tech.ghemotoc.data.LastChapterMark
import tech.ghemotoc.data.PublishProblem
import tech.ghemotoc.data.PublishStep
import tech.ghemotoc.data.PublishingPage
import tech.ghemotoc.data.daysToPick
import tech.ghemotoc.data.timeAfterSkippedHour
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.components.TabsRow
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.platform.ClockPicker
import tech.ghemotoc.ui.platform.DayPicker
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__publishing__lastChapter
import tech.ghemotoc.ui.resources.appWrite__publishing__time
import tech.ghemotoc.ui.resources.editor__bar__publish
import tech.ghemotoc.ui.resources.editor__bar__schedule
import tech.ghemotoc.ui.resources.editor__publish__backToOngoing
import tech.ghemotoc.ui.resources.editor__publish__cancelSchedule
import tech.ghemotoc.ui.resources.editor__publish__date
import tech.ghemotoc.ui.resources.editor__publish__headingNumbered
import tech.ghemotoc.ui.resources.editor__publish__lastHint
import tech.ghemotoc.ui.resources.editor__publish__lastMarked
import tech.ghemotoc.ui.resources.editor__publish__later
import tech.ghemotoc.ui.resources.editor__publish__markedBefore
import tech.ghemotoc.ui.resources.editor__publish__now
import tech.ghemotoc.ui.resources.editor__publish__saveDraft
import tech.ghemotoc.ui.resources.editor__publish__skippedHourNote
import tech.ghemotoc.ui.resources.editor__publish__staysCompleted
import tech.ghemotoc.ui.resources.editor__publish__unpublish
import tech.ghemotoc.ui.resources.editor__publish__updateButton
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.terms.TermsBeforePosting
import tech.ghemotoc.ui.theme.GhemotocSize

/**
 * What the window can do.
 *
 * @property run carries out a step; the window closes itself when a step that ends its task worked.
 * @property saveDraft saves the text now and closes the window.
 * @property tryAgain reads again where the chapter stands.
 */
internal class PublishActions(val run: (PublishStep) -> Unit, val saveDraft: () -> Unit, val tryAgain: () -> Unit)

/**
 * The window.
 *
 * @param page where the chapter stands, and whether a step is on its way.
 */
@Composable
internal fun PublishWindow(place: ChapterPlace, page: PublishingPage, actions: PublishActions, onClose: () -> Unit) {
    val choices = rememberPublishChoices()
    val open = page as? PublishingPage.Open
    // The step that was pressed last, to send again once new terms have a yes.
    var pressed by remember { mutableStateOf<PublishStep?>(null) }
    val steps = PublishActions(
        run = {
            pressed = it
            actions.run(it)
        },
        saveDraft = actions.saveDraft,
        tryAgain = actions.tryAgain,
    )
    WindowPage(
        windowName(place, open?.chapter?.stage),
        onClose,
        buttons = if (open == null) null else ({ StageButtons(open, choices, steps) }),
    ) {
        when (page) {
            PublishingPage.Loading -> LoadingPlaceholder(stringResource(Res.string.editor__bar__publish)) {
                SkeletonBlock(Modifier.fillMaxWidth().height(GhemotocSize.placeholderList))
            }
            is PublishingPage.Problem -> CouldNotLoad(page.problem, failedTries = 0, actions.tryAgain, wholePage = false)
            is PublishingPage.Open -> {
                StageContent(page, choices, steps)
                page.problem?.let { ProblemLine(stringResource(wordsFor(it))) }
            }
        }
    }
    TermsBeforePosting("publish", open?.problem == PublishProblem.NotActive, open?.isBusy == true) { pressed?.let(actions.run) }
}

/** "Publish chapter 4" for a draft; "Chapter 4" once it is out, and "Prologue" for a named part. */
@Composable
private fun windowName(place: ChapterPlace, stage: ChapterStage?): String {
    val isWaiting = stage != ChapterStage.Published && stage != ChapterStage.Scheduled
    val isPlainChapter = place.kind == PLAIN_CHAPTER && place.layout != POEM_LAYOUT
    if (isWaiting && isPlainChapter) return stringResource(Res.string.editor__publish__headingNumbered, place.number)
    return placeNameOf(place)
}

/** What each standing has to say or to pick. */
@Composable
private fun StageContent(page: PublishingPage.Open, choices: PublishChoices, actions: PublishActions) {
    val chapter = page.chapter
    when (chapter.stage) {
        ChapterStage.Draft, ChapterStage.Unpublished -> DraftChoices(chapter, choices)
        ChapterStage.Scheduled -> {
            standingText(chapter)?.let { WindowText(it) }
            MarkSwitch(chapter.last, page.isBusy, actions)
        }
        ChapterStage.Published -> {
            standingText(chapter)?.let { WindowText(it) }
            // Once it is on, only the story's settings take it off, as on the website (CALM-6).
            if (chapter.last?.isLast == true) {
                WindowText(stringResource(Res.string.editor__publish__lastMarked))
            } else {
                MarkSwitch(chapter.last, page.isBusy, actions)
            }
        }
    }
}

/** The buttons of each standing. */
@Composable
private fun StageButtons(page: PublishingPage.Open, choices: PublishChoices, actions: PublishActions) {
    val chapter = page.chapter
    when (chapter.stage) {
        ChapterStage.Draft, ChapterStage.Unpublished -> {
            val word = if (choices.isLater) Res.string.editor__bar__schedule else Res.string.editor__bar__publish
            MainButton(stringResource(word), onClick = { actions.run(choices.step(chapter)) }, isResting = page.isBusy)
            QuietButton(stringResource(Res.string.editor__publish__saveDraft), actions.saveDraft, isResting = page.isBusy)
        }
        ChapterStage.Scheduled ->
            QuietButton(
                stringResource(Res.string.editor__publish__cancelSchedule),
                onClick = { actions.run(PublishStep.CancelSchedule) },
                isResting = page.isBusy,
            )
        ChapterStage.Published -> {
            MainButton(
                stringResource(Res.string.editor__publish__updateButton),
                onClick = { actions.run(PublishStep.Update) },
                isResting = page.isBusy,
            )
            QuietButton(
                stringResource(Res.string.editor__publish__unpublish),
                onClick = { actions.run(PublishStep.Unpublish) },
                isResting = page.isBusy,
            )
        }
    }
}

/** Now or later, the last-chapter mark and the followers. */
@Composable
private fun DraftChoices(chapter: ChapterStanding, choices: PublishChoices) {
    TabsRow(
        listOf(stringResource(Res.string.editor__publish__now), stringResource(Res.string.editor__publish__later)),
        picked = if (choices.isLater) 1 else 0,
        onPick = { choices.isLater = it == 1 },
    )
    // Nobody hears of a chapter in a private story, or of a writer without followers.
    val canTell = chapter.followersToTell != 0 && !chapter.isStoryPrivate
    SettingsGroup {
        if (choices.isLater) row { WhenRows(choices) }
        if (chapter.last.takesMark) {
            row { LastChapterSwitch(chapter.last, choices.isLast(chapter)) { choices.pickedLast = it } }
        }
        if (canTell) {
            row { SwitchRow(tellText(chapter.followersToTell), hint = null, choices.tellsFollowers, onChange = { choices.tellsFollowers = it }) }
        }
    }
}

/** Which of the two pickers is open. */
private enum class OpenPicker { Day, Clock }

/** The day and the time; a tap on one opens the phone's own picker. */
@Composable
private fun WhenRows(choices: PublishChoices) {
    var open by rememberSaveable { mutableStateOf<OpenPicker?>(null) }
    val toggle = { picker: OpenPicker -> open = picker.takeUnless { open == it } }
    val close = { open = null }
    val days = remember { daysToPick(Clock.System.now()) }
    SettingRow(stringResource(Res.string.editor__publish__date), { toggle(OpenPicker.Day) }, value = pickedDayText(choices.time.day))
    if (open == OpenPicker.Day) DayPicker(choices.time, days, { choices.time = it }, close)
    SettingRow(stringResource(Res.string.appWrite__publishing__time), { toggle(OpenPicker.Clock) }, value = clockText(choices.time))
    if (open == OpenPicker.Clock) ClockPicker(choices.time, { choices.time = it }, close)
    timeAfterSkippedHour(choices.time)?.let {
        HintLine(stringResource(Res.string.editor__publish__skippedHourNote, clockText(it)))
    }
}

/** The mark on a chapter that is scheduled or out: a press saves at once. */
@Composable
private fun MarkSwitch(mark: LastChapterMark?, isBusy: Boolean, actions: PublishActions) = LastRow {
    LastChapterSwitch(mark, isOn = mark?.isLast == true, isBusy) { actions.run(PublishStep.MarkLast(it)) }
}

/** True when the chapter has the mark or can take it; false also when that couldn't be read. */
private val LastChapterMark?.takesMark: Boolean get() = this != null && (canMark || isLast)

/**
 * "Last chapter", with what it means once it is on. Nothing when this chapter can't take the mark.
 *
 * @param mark null when it couldn't be read.
 */
@Composable
private fun LastChapterSwitch(mark: LastChapterMark?, isOn: Boolean, isBusy: Boolean = false, onChange: (Boolean) -> Unit) {
    if (mark == null || !mark.takesMark) return
    SwitchRow(stringResource(Res.string.appWrite__publishing__lastChapter), lastChapterHint(mark, isOn), isOn, onChange, isLocked = isBusy)
}

/** What happens to the story, when it changes something: readers see "of 12", or it goes on. */
@Composable
private fun lastChapterHint(mark: LastChapterMark, isOn: Boolean): String? {
    val marked = mark.markedNumber
    if (marked == null) return if (isOn) stringResource(Res.string.editor__publish__lastHint, mark.number) else null
    val after = if (isOn) Res.string.editor__publish__staysCompleted else Res.string.editor__publish__backToOngoing
    return stringResource(Res.string.editor__publish__markedBefore, marked) + " " + stringResource(after, mark.number)
}
