/*
 * Loads Story stats and keeps what the writer picked at its top (S1-E16-38; boards D22 and D23 of
 * 27 Dec 2026; the website's src/features/story-stats/).
 * Who calls it: StoryStatsScreen.
 * What it calls next: WritingRepository for the stories to pick from and StoryStatsRepository for
 * the numbers, through GhemotocBackend.
 */
package tech.ghemotoc.ui.storystats

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.core.api.StoryStats
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.MyStory
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.StatsDays
import tech.ghemotoc.data.StatsPeriod
import tech.ghemotoc.data.daysOfPeriod
import tech.ghemotoc.data.romanianToday
import tech.ghemotoc.ui.library.LibraryPageLoader
import kotlin.time.Clock

/**
 * What the writer picked.
 *
 * @property storySlug the story, or null for every story.
 * @property ownDays the two dates, used only for "Two dates"; they start as the last thirty days.
 */
data class StatsChoice(val storySlug: String?, val period: StatsPeriod, val ownDays: StatsDays)

/** Where the numbers stand. */
sealed interface StatsNumbers {
    data object Loading : StatsNumbers

    /** The first of the two dates is after the second. */
    data object DatesInWrongOrder : StatsNumbers

    /** The story isn't among the ones this member writes. */
    data object NoSuchStory : StatsNumbers

    /** They could not be read. */
    data class Problem(val problem: DataProblem) : StatsNumbers

    /** The numbers. @property days the days they cover. */
    data class Ready(val stats: StoryStats, val days: StatsDays) : StatsNumbers
}

/** The page. @param storySlug the story it opens on, or null for every story. */
class StoryStatsViewModel(private val backend: GhemotocBackend, storySlug: String?) : ViewModel() {
    private val today = romanianToday(Clock.System.now())
    private val picked = MutableStateFlow(firstChoice(storySlug))
    private val currentNumbers = MutableStateFlow<StatsNumbers>(StatsNumbers.Loading)
    private val tries = MutableStateFlow(0)
    private val hasPremium = MutableStateFlow(false)

    /** Loads the stories to pick from. */
    val loader = LibraryPageLoader(viewModelScope, backend.session.signInState) { stories() }

    /** What is picked. */
    val choice: StateFlow<StatsChoice> = picked.asStateFlow()

    /** The numbers of the choice. */
    val numbers: StateFlow<StatsNumbers> = currentNumbers.asStateFlow()

    /** Whether this writer may pick every period; the last numbers said so. */
    val isPremium: StateFlow<Boolean> = hasPremium.asStateFlow()

    init {
        val hasStories = loader.state.map { it is ScreenState.Ready }.distinctUntilChanged()
        viewModelScope.launch {
            // A new choice stops the question still on its way, so an old answer never shows under it.
            combine(hasStories, picked, tries) { isReady, choice, _ -> choice.takeIf { isReady } }
                .collectLatest { if (it != null) load(it) }
        }
    }

    /** Another story, or null for every story. */
    fun pickStory(storySlug: String?) = picked.update { it.copy(storySlug = storySlug) }

    /** Another period. */
    fun pickPeriod(period: StatsPeriod) = picked.update { it.copy(period = period) }

    /** Another of the two dates. */
    fun pickDays(days: StatsDays) = picked.update { it.copy(ownDays = days) }

    /** Try again on Could not load. */
    fun tryAgain() = tries.update { it + 1 }

    private fun firstChoice(storySlug: String?): StatsChoice {
        val month = StatsPeriod.LastThirtyDays
        val days = daysOfPeriod(month, today, own = StatsDays(today, today)) ?: StatsDays(today, today)
        return StatsChoice(storySlug, month, days)
    }

    /** Reads the numbers of [choice]. */
    private suspend fun load(choice: StatsChoice) {
        val days = daysOfPeriod(choice.period, today, choice.ownDays)
        if (days == null) {
            currentNumbers.value = StatsNumbers.DatesInWrongOrder
            return
        }
        currentNumbers.value = StatsNumbers.Loading
        currentNumbers.value = when (val answer = backend.storyStats.numbers(choice.storySlug, days)) {
            is DataResult.Failure -> StatsNumbers.Problem(answer.problem)
            is DataResult.Success -> {
                val stats = answer.value
                if (stats != null) hasPremium.value = stats.deep
                stats?.let { StatsNumbers.Ready(it, days) } ?: StatsNumbers.NoSuchStory
            }
        }
    }

    /** The member's own stories. */
    private suspend fun stories(): DataResult<List<MyStory>> = when (val answer = backend.writing.everything()) {
        is DataResult.Failure -> answer
        is DataResult.Success -> DataResult.Success(answer.value.stories)
    }
}
