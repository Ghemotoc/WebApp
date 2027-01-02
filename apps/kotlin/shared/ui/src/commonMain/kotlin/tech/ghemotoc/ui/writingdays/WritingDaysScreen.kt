/*
 * Writing days: this week, the writing month and the member's own target on one page (S1-E16-103;
 * the website shows the first two in the Writers' hub and the choices in Settings, Reading).
 * Who calls it: RouteScreen; the Write tab and links to /settings#writing-days open it.
 * What it calls next: WritingDaysRepository through SettingsPageModel; WritingWeek for the seven days.
 */
package tech.ghemotoc.ui.writingdays

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.rules.groupedNumber
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.MOST_WRITING_DAYS
import tech.ghemotoc.data.WritingDays
import tech.ghemotoc.data.monthGoalChoices
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.ProgressBar
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__writingDaysHint
import tech.ghemotoc.ui.resources.hub__hub__writingDays__closesIn
import tech.ghemotoc.ui.resources.hub__hub__writingDays__closesToday
import tech.ghemotoc.ui.resources.hub__hub__writingDays__heading
import tech.ghemotoc.ui.resources.hub__hub__writingDays__monthHeading
import tech.ghemotoc.ui.resources.hub__hub__writingDays__monthLine
import tech.ghemotoc.ui.resources.settingsReading__writing__daysOption
import tech.ghemotoc.ui.resources.settingsReading__writing__goal
import tech.ghemotoc.ui.resources.settingsReading__writing__goalOption
import tech.ghemotoc.ui.resources.settingsReading__writing__noStreakUnder18
import tech.ghemotoc.ui.resources.settingsReading__writing__noTarget
import tech.ghemotoc.ui.resources.settingsReading__writing__saveFailed
import tech.ghemotoc.ui.resources.settingsReading__writing__streak
import tech.ghemotoc.ui.resources.settingsReading__writing__streakHint
import tech.ghemotoc.ui.resources.settingsReading__writing__target
import tech.ghemotoc.ui.settings.SavedSettings
import tech.ghemotoc.ui.settings.SettingsFrame
import tech.ghemotoc.ui.settings.SettingsPageModel
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace

/** Keeps the page while the phone turns. */
class WritingDaysViewModel(private val backend: GhemotocBackend) : ViewModel() {
    /** Its state. */
    val model = SettingsPageModel(viewModelScope, backend.session.signInState, backend.writingDays::now)

    /** Saves a choice. The three are saved together, and the week is read again for the streak. */
    fun change(now: WritingDays, apply: (WritingDays) -> WritingDays) =
        model.changeAndReadAgain(apply) { backend.writingDays.saveChoices(apply(now)) }
}

/** The page. @param modifier size and padding from the frame. */
@Composable
fun WritingDaysScreen(modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "writing-days") { WritingDaysViewModel(backend) }
    val title = stringResource(Res.string.hub__hub__writingDays__heading)
    SettingsFrame(title, modifier) {
        SavedSettings(model.model, title, stringResource(Res.string.settingsReading__writing__saveFailed)) { days ->
            if (days.isWeekShown) {
                WritingWeek(days)
                WritingMonthPart(days)
            }
            Choices(days) { model.change(days, it) }
        }
    }
}

/** "6,240 of 15,000 words · 41% of the goal", with the bar and the days that are left. */
@Composable
private fun WritingMonthPart(days: WritingDays) {
    val language = interfaceLanguage()
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        SectionTitle(stringResource(Res.string.hub__hub__writingDays__monthHeading))
        ProgressBar(days.monthPercent / 100f)
        HintLine(
            stringResource(
                Res.string.hub__hub__writingDays__monthLine,
                groupedNumber(days.month.words, language),
                groupedNumber(days.monthGoal, language),
                days.monthPercent,
            ),
        )
        HintLine(
            if (days.daysLeft == 0) {
                stringResource(Res.string.hub__hub__writingDays__closesToday)
            } else {
                pluralStringResource(Res.plurals.hub__hub__writingDays__closesIn, days.daysLeft, days.daysLeft)
            }.replaceFirstChar(Char::uppercase),
        )
    }
}

/** The target, the month's goal and, from 18, the streak. */
@Composable
private fun Choices(days: WritingDays, onChange: ((WritingDays) -> WritingDays) -> Unit) {
    val language = interfaceLanguage()
    val none = PickChoice<Int?>(null, stringResource(Res.string.settingsReading__writing__noTarget))
    val targets = (1..MOST_WRITING_DAYS).map {
        PickChoice<Int?>(it, pluralStringResource(Res.plurals.settingsReading__writing__daysOption, it, it))
    }
    val goals = monthGoalChoices.map {
        PickChoice(it, stringResource(Res.string.settingsReading__writing__goalOption, groupedNumber(it, language)))
    }
    Column {
        SettingsGroup {
            row {
                PickRow(stringResource(Res.string.settingsReading__writing__target), listOf(none) + targets, days.daysPerWeek) { target ->
                    onChange { it.copy(daysPerWeek = target) }
                }
            }
            row {
                PickRow(stringResource(Res.string.settingsReading__writing__goal), goals, days.monthGoal) { goal ->
                    onChange { it.copy(monthGoal = goal) }
                }
            }
            if (days.canShowStreak) {
                row {
                    SwitchRow(
                        stringResource(Res.string.settingsReading__writing__streak),
                        stringResource(Res.string.settingsReading__writing__streakHint),
                        days.showsStreak,
                        onChange = { isOn -> onChange { it.copy(showsStreak = isOn) } },
                    )
                }
            }
        }
        if (!days.canShowStreak) {
            HintLine(stringResource(Res.string.settingsReading__writing__noStreakUnder18), Modifier.padding(top = GhemotocSpace.small))
        }
        HintLine(stringResource(Res.string.appWrite__writingDaysHint), Modifier.padding(top = GhemotocSpace.small))
    }
}
