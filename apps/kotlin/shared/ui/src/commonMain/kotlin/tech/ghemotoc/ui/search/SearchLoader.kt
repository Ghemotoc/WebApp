/*
 * What Search does (APPS-HUB-5; boards A07, A08, X09 and X41): what was typed, what was searched and
 * what came back.
 * Who calls it: SearchViewModel, with its own scope.
 * What it calls next: StoryListRepository and SearchRepository through PagedLoader; MoodsRepository
 * for the Mood filter (S1-E5-16); RecentSearches.
 */
package tech.ghemotoc.ui.search

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.Mood
import tech.ghemotoc.data.MoodsRepository
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.state.Listed
import tech.ghemotoc.ui.state.PagedLoader
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.StoryListRepository
import tech.ghemotoc.ui.stories.StoryListRequest

/** The database looks for nothing shorter. */
private const val SHORTEST_TERM = 2

/** The database takes no longer term. */
const val LONGEST_TERM = 200

/** A tag is typed the way it is written on a story: "#set in romania". */
private const val TAG_SIGN = '#'

/** The results' tabs. Forums join them once the app has forums. */
enum class SearchTab { Stories, Writers }

/** One search. @property words what to look for. @property isTag stories with that tag only. */
data class Searched(val words: String, val isTag: Boolean) {
    /** The search as the reader types it. */
    val asTyped: String get() = if (isTag) "$TAG_SIGN$words" else words
}

/** The search in [typed], or null when it is too short to look for. */
fun searchIn(typed: String): Searched? {
    val trimmed = typed.trim()
    val isTag = trimmed.startsWith(TAG_SIGN)
    val words = trimmed.trimStart(TAG_SIGN).trim().take(LONGEST_TERM)
    return if (words.length < SHORTEST_TERM) null else Searched(words, isTag)
}

/** Runs searches. Nothing is sent while the reader is still typing. */
class SearchLoader(
    private val scope: CoroutineScope,
    signInState: Flow<SignInState>,
    private val stories: StoryListRepository,
    private val search: SearchRepository,
    private val moodList: MoodsRepository,
    val recent: RecentSearches,
) {
    private val currentSearch = MutableStateFlow<Searched?>(null)
    private val currentTab = MutableStateFlow(SearchTab.Stories)
    private val currentSuggestion = MutableStateFlow<String?>(null)
    private val currentMoods = MutableStateFlow<List<Mood>>(emptyList())
    private var moodsReading: Job? = null

    /** What the results are for, or null on the first page. */
    val searched: StateFlow<Searched?> = currentSearch.asStateFlow()

    /** The tab on screen. */
    val tab: StateFlow<SearchTab> = currentTab.asStateFlow()

    /** What the reader may have meant, when no story was found. */
    val suggestion: StateFlow<String?> = currentSuggestion.asStateFlow()

    /** The moods the results can be narrowed to; empty until they are read. */
    val moods: StateFlow<List<Mood>> = currentMoods.asStateFlow()

    /** The stories found. */
    val foundStories = PagedLoader<StoryListRequest, StoryCardAnswer>(scope, signInState, idOf = { it.id }) { request, isMember, offset ->
        stories.page(request, isMember, offset).map { Listed(it.total, it.stories) }
    }

    /** The writers found; asked for only once their tab opens. */
    val foundWriters = PagedLoader<String, FoundWriter>(scope, signInState, idOf = { it.handle }) { words, _, offset ->
        search.writers(words, offset)
    }

    init {
        scope.launch {
            // The newest search wins: a hint for the one before is dropped.
            combine(foundStories.request, foundStories.state, ::wordsWithNothing).collectLatest { words ->
                currentSuggestion.value = null
                if (words != null) currentSuggestion.value = search.suggestion(words)
            }
        }
    }

    /**
     * Searches for [typed] and keeps it among the recent searches.
     *
     * @return false when it is too short, and nothing was asked.
     */
    fun submit(typed: String): Boolean {
        val wanted = searchIn(typed) ?: return false
        recent.add(wanted.asTyped)
        currentTab.value = SearchTab.Stories
        currentSearch.value = wanted
        foundWriters.show(null)
        foundStories.show(
            StoryListRequest(if (wanted.isTag) StoryListKind.Tag else StoryListKind.Search, key = wanted.words),
        )
        readMoods()
        return true
    }

    /** Reads the moods once, beside the results, which never wait for them. A failed try is repeated at the next search. */
    private fun readMoods() {
        if (currentMoods.value.isNotEmpty() || moodsReading?.isActive == true) return
        moodsReading = scope.launch {
            val answer = moodList.all()
            if (answer is DataResult.Success) currentMoods.value = answer.value
        }
    }

    /** Opens a tab; the writers are looked for the first time. */
    fun openTab(tab: SearchTab) {
        currentTab.value = tab
        if (tab == SearchTab.Writers) foundWriters.show(currentSearch.value?.words)
    }

    /** Back to the first page. */
    fun clear() {
        currentSearch.value = null
        foundStories.show(null)
        foundWriters.show(null)
    }
}

/** The words of a plain search that found nothing, or null: then there is no need for a hint. */
private fun wordsWithNothing(request: StoryListRequest?, state: ScreenState<Listed<StoryCardAnswer>>): String? {
    val foundNothing = state is ScreenState.Ready && state.value.items.isEmpty()
    val isPlainSearch = request?.kind == StoryListKind.Search && !request.isFiltered
    return if (foundNothing && isPlainSearch) request?.key else null
}
