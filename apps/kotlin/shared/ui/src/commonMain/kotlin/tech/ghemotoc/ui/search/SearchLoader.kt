/*
 * What Search does (APPS-HUB-5; boards A07, A08, X09 and X41): what was typed, what was searched and
 * what came back.
 * Who calls it: SearchViewModel, with its own scope.
 * What it calls next: StoryListRepository and SearchRepository through PagedLoader;
 * FilterChoicesLoader for the Filter window; RecentSearches.
 */
package tech.ghemotoc.ui.search

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.launch
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.forums.FoundPostAnswer
import tech.ghemotoc.ui.spaces.SpaceAnswer
import tech.ghemotoc.ui.state.Listed
import tech.ghemotoc.ui.state.PagedLoader
import tech.ghemotoc.ui.stories.FilterChoices
import tech.ghemotoc.ui.stories.FilterChoicesLoader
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

/** The results' tabs, in the website's order. */
enum class SearchTab { Stories, Writers, Together, Spaces }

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
    private val filters: FilterChoicesLoader,
    val recent: RecentSearches,
) {
    private val currentSearch = MutableStateFlow<Searched?>(null)
    private val currentTab = MutableStateFlow(SearchTab.Stories)
    private val currentSuggestion = MutableStateFlow<String?>(null)

    /** What the results are for, or null on the first page. */
    val searched: StateFlow<Searched?> = currentSearch.asStateFlow()

    /** The tab on screen. */
    val tab: StateFlow<SearchTab> = currentTab.asStateFlow()

    /** What the reader may have meant, when no story was found. */
    val suggestion: StateFlow<String?> = currentSuggestion.asStateFlow()

    /** What the results can be narrowed to. */
    val filterChoices: StateFlow<FilterChoices> = filters.choices

    /** The stories found. */
    val foundStories = PagedLoader<StoryListRequest, StoryCardAnswer>(scope, signInState, idOf = { it.id }) { request, isMember, offset ->
        stories.page(request, isMember, offset).map { Listed(it.total, it.stories) }
    }

    /** The writers found; asked for only once their tab opens. */
    val foundWriters = PagedLoader<String, FoundWriter>(scope, signInState, idOf = { it.handle }) { words, _, offset ->
        search.writers(words, offset)
    }

    /** The threads and posts found, asked for like the writers. */
    val foundTogether = PagedLoader<String, FoundPostAnswer>(scope, signInState, idOf = { it.id }) { words, _, offset ->
        search.together(words, offset)
    }

    /** The spaces found, asked for like the writers. */
    val foundSpaces = PagedLoader<String, SpaceAnswer>(scope, signInState, idOf = { it.id }) { words, _, offset ->
        search.spaces(words, offset)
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
        forgetOtherTabs()
        foundStories.show(
            StoryListRequest(if (wanted.isTag) StoryListKind.Tag else StoryListKind.Search, key = wanted.words),
        )
        filters.read()
        return true
    }

    /** Opens a tab; what it lists is looked for the first time. */
    fun openTab(tab: SearchTab) {
        currentTab.value = tab
        val words = currentSearch.value?.words
        when (tab) {
            SearchTab.Stories -> Unit
            SearchTab.Writers -> foundWriters.show(words)
            SearchTab.Together -> foundTogether.show(words)
            SearchTab.Spaces -> foundSpaces.show(words)
        }
    }

    /** Asks again for the open tab's list. */
    fun tryAgain() = openList().tryAgain()

    /** Asks for the next rows of the open tab's list. */
    fun loadMore() = openList().loadMore()

    private fun openList(): PagedLoader<*, *> = when (currentTab.value) {
        SearchTab.Stories -> foundStories
        SearchTab.Writers -> foundWriters
        SearchTab.Together -> foundTogether
        SearchTab.Spaces -> foundSpaces
    }

    /** The other tabs wait until they are opened for the new search. */
    private fun forgetOtherTabs() = listOf(foundWriters, foundTogether, foundSpaces).forEach { it.show(null) }

    /** Back to the first page. */
    fun clear() {
        currentSearch.value = null
        foundStories.show(null)
        forgetOtherTabs()
    }
}

/** The words of a plain search that found nothing, or null: then there is no need for a hint. */
private fun wordsWithNothing(request: StoryListRequest?, state: ScreenState<Listed<StoryCardAnswer>>): String? {
    val foundNothing = state is ScreenState.Ready && state.value.items.isEmpty()
    val isPlainSearch = request?.kind == StoryListKind.Search && !request.isFiltered
    return if (foundNothing && isPlainSearch) request?.key else null
}
