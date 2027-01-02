/*
 * Story stats: how the writer's stories are read, one story or every one, over a period
 * (S1-E16-38; boards D22 and D23 of 27 Dec 2026; the website's StoryStatsPage.tsx).
 * Who calls it: RouteScreen for AppRoute.StoryStats, from Write, a story's page and Home's tips.
 * What it calls next: StoryStatsViewModel; StatsSections for the numbers.
 */
package tech.ghemotoc.ui.storystats

import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlin.time.Clock
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.rules.CalendarDay
import tech.ghemotoc.data.MyStory
import tech.ghemotoc.data.PickedTime
import tech.ghemotoc.data.StatsDays
import tech.ghemotoc.data.StatsPeriod
import tech.ghemotoc.data.romanianToday
import tech.ghemotoc.data.statsDaysToPick
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.RowInGroup
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.platform.DayPicker
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.storyStats__everyStory
import tech.ghemotoc.ui.resources.storyStats__filters__datesMissing
import tech.ghemotoc.ui.resources.storyStats__filters__from
import tech.ghemotoc.ui.resources.storyStats__filters__period
import tech.ghemotoc.ui.resources.storyStats__filters__story
import tech.ghemotoc.ui.resources.storyStats__filters__to
import tech.ghemotoc.ui.resources.storyStats__notFound
import tech.ghemotoc.ui.resources.storyStats__signedOut
import tech.ghemotoc.ui.resources.storyStats__title
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.write.pickedDayText

/**
 * The page.
 *
 * @param storySlug the story it opens on, or null for every story.
 * @param modifier size and padding from the frame.
 */
@Composable
fun StoryStatsScreen(storySlug: String?, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "story-stats") { StoryStatsViewModel(backend, storySlug) }
    val stories by model.loader.state.collectAsStateWithLifecycle()
    val name = stringResource(Res.string.storyStats__title)
    ListPage(modifier, bar = { ScreenTopBar(name) }) {
        ListPageState(
            stories,
            name,
            model.loader::tryAgain,
            loading = { RowsSkeleton() },
            signedOut = { StartPage { StartMessage(stringResource(Res.string.storyStats__signedOut)) { JoinOrLogIn() } } },
        ) { StatsPage(it, model) }
    }
}

/** What is picked, and its numbers under it. */
@Composable
private fun StatsPage(stories: List<MyStory>, model: StoryStatsViewModel) {
    val choice by model.choice.collectAsStateWithLifecycle()
    val numbers by model.numbers.collectAsStateWithLifecycle()
    val isPremium by model.isPremium.collectAsStateWithLifecycle()
    var showsEarlier by rememberSaveable(choice.storySlug) { mutableStateOf(false) }
    val words = rememberStatsWords()
    val storyTitle = stories.find { it.slug == choice.storySlug }?.title ?: stringResource(Res.string.storyStats__everyStory)
    PageList {
        item(key = "choice") {
            PageSection(top = GhemotocSpace.small) { ChoiceRows(stories, choice, isPremium, numbers == StatsNumbers.DatesInWrongOrder, model) }
        }
        when (val shown = numbers) {
            StatsNumbers.Loading -> item(key = "loading") {
                PageSection(top = GhemotocSpace.huge) { LoadingPlaceholder(stringResource(Res.string.storyStats__title)) { RowsSkeleton() } }
            }
            // The words stand beside the dates.
            StatsNumbers.DatesInWrongOrder -> Unit
            StatsNumbers.NoSuchStory -> item(key = "none") {
                PageSection(top = GhemotocSpace.huge) { PageText(stringResource(Res.string.storyStats__notFound)) }
            }
            is StatsNumbers.Problem -> item(key = "problem") {
                PageSection(top = GhemotocSpace.huge) { CouldNotLoad(shown.problem, failedTries = 0, model::tryAgain, wholePage = false) }
            }
            is StatsNumbers.Ready -> statsSections(
                StatsPageContent(shown.stats, words, shown.days, storyTitle, isEveryStory = choice.storySlug == null, showsEarlier) { showsEarlier = it },
            )
        }
    }
}

/** The story and the period, and the two dates once they are asked for. */
@Composable
private fun ChoiceRows(stories: List<MyStory>, choice: StatsChoice, isPremium: Boolean, isWrongOrder: Boolean, model: StoryStatsViewModel) {
    val everyStory = PickChoice<String?>(null, stringResource(Res.string.storyStats__everyStory))
    val periods = StatsPeriod.entries.filter { isPremium || it.isForEveryWriter }.map { PickChoice(it, stringResource(it.words)) }
    SettingsGroup {
        row {
            PickRow(
                stringResource(Res.string.storyStats__filters__story),
                listOf(everyStory) + stories.map { PickChoice<String?>(it.slug, it.title) },
                choice.storySlug,
                model::pickStory,
            )
        }
        row { PickRow(stringResource(Res.string.storyStats__filters__period), periods, choice.period, model::pickPeriod) }
        if (choice.period == StatsPeriod.TwoDates) row { DateRows(choice.ownDays, isWrongOrder, model::pickDays) }
    }
}

/** Which of the two calendars is open. */
private enum class OpenDate { First, Last }

/** The two dates; a tap on one opens the phone's own calendar. */
@Composable
private fun DateRows(days: StatsDays, isWrongOrder: Boolean, onPick: (StatsDays) -> Unit) {
    var open by rememberSaveable { mutableStateOf<OpenDate?>(null) }
    val toggle = { date: OpenDate -> open = date.takeUnless { open == it } }
    val range = remember { statsDaysToPick(romanianToday(Clock.System.now())) }
    Column {
        RowInGroup(isLast = false) {
            SettingRow(stringResource(Res.string.storyStats__filters__from), { toggle(OpenDate.First) }, value = pickedDayText(days.first))
        }
        if (open == OpenDate.First) DayPicker(atMidnight(days.first), range, { onPick(days.copy(first = it.day)) }, onClose = { open = null })
        RowInGroup(isLast = true) {
            SettingRow(stringResource(Res.string.storyStats__filters__to), { toggle(OpenDate.Last) }, value = pickedDayText(days.last))
        }
        if (open == OpenDate.Last) DayPicker(atMidnight(days.last), range, { onPick(days.copy(last = it.day)) }, onClose = { open = null })
        if (isWrongOrder) ProblemLine(stringResource(Res.string.storyStats__filters__datesMissing))
    }
}

/** The calendar takes a day with a time; only the day counts here. */
private fun atMidnight(day: CalendarDay) = PickedTime(day, hour = 0, minute = 0)
