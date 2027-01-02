/*
 * Reading days and the reading goal, on one page (S1-E16-109; on the website the first is in
 * Settings, Reading and the second in the Library's own box).
 * Who calls it: RouteScreen; Library › History, Settings › Reading and links to /settings#reading-days open it.
 * What it calls next: ReadingDaysRepository through SettingsPageModel.
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.library__goal__count
import tech.ghemotoc.ui.resources.library__goal__form
import tech.ghemotoc.ui.resources.library__goal__formIntro
import tech.ghemotoc.ui.resources.library__goal__forms__any
import tech.ghemotoc.ui.resources.library__goal__forms__fiction
import tech.ghemotoc.ui.resources.library__goal__forms__nonfiction_essays
import tech.ghemotoc.ui.resources.library__goal__forms__plays
import tech.ghemotoc.ui.resources.library__goal__forms__poetry
import tech.ghemotoc.ui.resources.library__goal__label
import tech.ghemotoc.ui.resources.library__goal__noneBody
import tech.ghemotoc.ui.resources.library__goal__remove
import tech.ghemotoc.ui.resources.library__goal__set
import tech.ghemotoc.ui.resources.library__habit__changeFailed
import tech.ghemotoc.ui.resources.library__habit__heading
import tech.ghemotoc.ui.resources.library__habit__keepIt
import tech.ghemotoc.ui.resources.library__habit__needsTarget
import tech.ghemotoc.ui.resources.library__habit__offBody
import tech.ghemotoc.ui.resources.library__habit__remindMe
import tech.ghemotoc.ui.resources.library__habit__reminderTime
import tech.ghemotoc.ui.resources.library__habit__target
import tech.ghemotoc.ui.resources.library__habit__targetLine
import tech.ghemotoc.ui.resources.library__habit__turnOff
import tech.ghemotoc.ui.resources.library__habit__turnOffConfirm
import tech.ghemotoc.ui.resources.library__habit__turnOffYes
import tech.ghemotoc.ui.resources.library__habit__turnOn
import tech.ghemotoc.ui.resources.settingsReading__days__intro
import tech.ghemotoc.ui.resources.settingsReading__days__remindHint
import tech.ghemotoc.ui.resources.settingsReading__writing__noTarget
import tech.ghemotoc.ui.settings.SavedSettings
import tech.ghemotoc.ui.settings.SettingsFrame
import tech.ghemotoc.ui.settings.SettingsPageModel
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The goal the page starts from, as on the website. */
private val firstGoal = ReadingGoalChoice(storiesPerMonth = 5)

/** Keeps the page while the phone turns, and saves each choice at once. */
class ReadingDaysViewModel(backend: GhemotocBackend) : ViewModel() {
    private val repository = ReadingDaysRepository(backend.calls)

    /** Its state. */
    val model = SettingsPageModel(viewModelScope, backend.session.signInState, repository::now)

    /** Turns reading days on. */
    fun start() = model.changeAndReadAgain({ it.copy(habit = it.habit ?: ReadingHabitAnswer()) }, repository::start)

    /** Turns reading days off; the minutes go. */
    fun stop() = model.changeAndReadAgain({ it.copy(habit = null) }, repository::stop)

    /** Saves the target and the reminder together. */
    fun change(habit: ReadingHabitAnswer) =
        model.change({ it.copy(habit = habit) }) { repository.save(habit) }

    /** Saves the goal; null removes it. What counts depends on the story form, so the page is read again. */
    fun changeGoal(goal: ReadingGoalChoice?) =
        model.changeAndReadAgain({ it.copy(goal = it.goal.copy(goal = goal)) }) { repository.saveGoal(goal) }
}

/** The page. @param modifier size and padding from the frame. */
@Composable
fun ReadingDaysScreen(modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "reading-days") { ReadingDaysViewModel(backend) }
    var isAsking by rememberSaveable { mutableStateOf(false) }
    val title = stringResource(Res.string.library__habit__heading)
    SettingsFrame(title, modifier) {
        SavedSettings(model.model, title, stringResource(Res.string.library__habit__changeFailed)) { choices ->
            val habit = choices.habit
            if (habit == null) DaysOff(model::start) else DaysOn(habit, model::change, onTurnOff = { isAsking = true })
            if (choices.goal.isShown) GoalPart(choices.goal.goal, model::changeGoal)
        }
    }
    if (isAsking) {
        TurnOffQuestion(
            onTurnOff = {
                isAsking = false
                model.stop()
            },
            onKeep = { isAsking = false },
        )
    }
}

/** What reading days are, and the button; nothing is counted until it is pressed. */
@Composable
private fun DaysOff(onStart: () -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        HintLine(stringResource(Res.string.library__habit__offBody))
        QuietButton(stringResource(Res.string.library__habit__turnOn), onStart)
    }
}

/** The target, the reminder and the way to stop. */
@Composable
private fun DaysOn(habit: ReadingHabitAnswer, onChange: (ReadingHabitAnswer) -> Unit, onTurnOff: () -> Unit) {
    val none = PickChoice<Int?>(null, stringResource(Res.string.settingsReading__writing__noTarget))
    val targets = targetChoices(habit.target).map {
        PickChoice<Int?>(it, stringResource(Res.string.library__habit__targetLine, it))
    }
    val hasTarget = habit.target != null
    val hint = if (hasTarget) Res.string.settingsReading__days__remindHint else Res.string.library__habit__needsTarget
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        HintLine(stringResource(Res.string.settingsReading__days__intro))
        SettingsGroup {
            row {
                PickRow(stringResource(Res.string.library__habit__target), listOf(none) + targets, habit.target) {
                    onChange(habit.withTarget(it))
                }
            }
            row {
                SwitchRow(
                    stringResource(Res.string.library__habit__remindMe),
                    stringResource(hint),
                    habit.remindersOn,
                    onChange = { onChange(habit.withReminder(it)) },
                    isLocked = !hasTarget,
                )
            }
            val time = habit.reminderTime
            if (habit.remindersOn && time != null) {
                row {
                    val times = reminderTimes(habit.isUnder18, time).map { PickChoice(it, it) }
                    PickRow(stringResource(Res.string.library__habit__reminderTime), times, time) {
                        onChange(habit.copy(reminderTime = it))
                    }
                }
            }
        }
        LinkButton(stringResource(Res.string.library__habit__turnOff), onTurnOff)
    }
}

/** The reading goal: the button before there is one, then the number, the story form and the way to remove it. */
@Composable
private fun GoalPart(goal: ReadingGoalChoice?, onChange: (ReadingGoalChoice?) -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        SectionTitle(stringResource(Res.string.library__goal__label))
        if (goal == null) {
            HintLine(stringResource(Res.string.library__goal__noneBody))
            QuietButton(stringResource(Res.string.library__goal__set), { onChange(firstGoal) })
        } else {
            HintLine(stringResource(Res.string.library__goal__formIntro))
            GoalRows(goal, onChange)
            LinkButton(stringResource(Res.string.library__goal__remove), { onChange(null) })
        }
    }
}

/** What to read and how many a month. */
@Composable
private fun GoalRows(goal: ReadingGoalChoice, onChange: (ReadingGoalChoice) -> Unit) {
    val forms = goalForms.map { PickChoice(it, stringResource(goalFormName(it))) }
    val counts = (1..MOST_STORIES_A_MONTH).map { PickChoice(it, it.toString()) }
    SettingsGroup {
        row {
            PickRow(stringResource(Res.string.library__goal__form), forms, goal.categorySlug) {
                onChange(goal.copy(categorySlug = it))
            }
        }
        row {
            PickRow(stringResource(Res.string.library__goal__count), counts, goal.storiesPerMonth) {
                onChange(goal.copy(storiesPerMonth = it))
            }
        }
    }
}

/** The name of a story form; a form this version doesn't know reads as any story. */
internal fun goalFormName(categorySlug: String?): StringResource = when (categorySlug) {
    "fiction" -> Res.string.library__goal__forms__fiction
    "poetry" -> Res.string.library__goal__forms__poetry
    "nonfiction_essays" -> Res.string.library__goal__forms__nonfiction_essays
    "plays" -> Res.string.library__goal__forms__plays
    else -> Res.string.library__goal__forms__any
}

/** Asks once, because the minutes can't come back. */
@Composable
private fun TurnOffQuestion(onTurnOff: () -> Unit, onKeep: () -> Unit) {
    WindowPage(
        stringResource(Res.string.library__habit__turnOff),
        onClose = onKeep,
        buttons = {
            MainButton(stringResource(Res.string.library__habit__turnOffYes), onTurnOff)
            QuietButton(stringResource(Res.string.library__habit__keepIt), onKeep)
        },
    ) {
        WindowText(stringResource(Res.string.library__habit__turnOffConfirm))
    }
}
