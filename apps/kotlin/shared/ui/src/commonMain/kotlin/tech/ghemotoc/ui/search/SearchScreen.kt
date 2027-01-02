/*
 * Search (APPS-HUB-5; S1-E16-18b; boards A07 first page, A08 results, A08b filter, X09 a tag and X41
 * nothing found; the Together and Spaces tabs since S1-E16-39).
 * Who calls it: SearchRoot, the iPhone's Search tab, and RouteScreen on Android, where Home's search
 * button opens it.
 * On an iPhone the field is Apple's own, at the foot (S1-E16-65, AppleSearch.kt); elsewhere it is ours.
 * What it calls next: SearchViewModel; the story, writer, thread, space, list and Browse pages through
 * LocalAppNavigator.
 */
package tech.ghemotoc.ui.search

import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.platform.LocalFocusManager
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.forums.FoundPostAnswer
import tech.ghemotoc.ui.navigation.AppNavigator
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.LocalDrawsBackButton
import tech.ghemotoc.ui.platform.DeviceNotes
import tech.ghemotoc.ui.platform.rememberDeviceNotes
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSearch__placeholder
import tech.ghemotoc.ui.resources.search__page__heading
import tech.ghemotoc.ui.resources.search__page__tooShort
import tech.ghemotoc.ui.spaces.SpaceAnswer
import tech.ghemotoc.ui.state.Listed
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.stories.FilterChoices
import tech.ghemotoc.ui.stories.FilterChoicesLoader
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.StoryFilterState
import tech.ghemotoc.ui.stories.StoryFilterWindow
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.StoryListRepository
import tech.ghemotoc.ui.stories.StoryListRequest
import tech.ghemotoc.ui.story.interfaceLanguage

/** Keeps the search and its results while a story is open on top or the phone turns. */
class SearchViewModel(backend: GhemotocBackend, notes: DeviceNotes, language: String) : ViewModel() {
    /** What is in the field. */
    var typed by mutableStateOf("")

    /** True after a search for a single letter, until the field changes. */
    var isTooShort by mutableStateOf(false)

    /** Runs the searches. */
    val loader = SearchLoader(
        scope = viewModelScope,
        signInState = backend.session.signInState,
        stories = StoryListRepository(backend.calls, language),
        search = SearchRepository(backend.calls, language),
        filters = FilterChoicesLoader(viewModelScope, backend.moods, backend.calls),
        recent = RecentSearches(notes),
    )

    /** The reader changed the field. An empty one brings the first page back. */
    fun type(text: String) {
        typed = text
        isTooShort = false
        if (text.isEmpty()) loader.clear()
        loader.whileTyping(text)
    }

    /** Searches for [text], and shows it in the field. @return true when a search started. */
    fun search(text: String): Boolean {
        typed = text
        isTooShort = !loader.submit(text)
        return !isTooShort
    }
}

/** What a tap on the page can do. */
class SearchActions(
    val searchFor: (String) -> Unit,
    val removeRecent: (String) -> Unit,
    val openTab: (SearchTab) -> Unit,
    val changeStories: (StoryListRequest) -> Unit,
    /** Asks again for the open tab's list. */
    val tryAgain: () -> Unit,
    /** The next rows of the open tab's list. */
    val more: () -> Unit,
    val openStory: (storySlug: String) -> Unit,
    val openWriter: (handle: String) -> Unit,
    val openSpace: (spaceSlug: String) -> Unit,
    val openList: (StoryListKind, key: String?) -> Unit,
    val browse: () -> Unit,
    val openClassics: () -> Unit,
)

/** The tags on the page: the week's most read, and those that match what is being typed. */
class SearchTags(val trending: List<String> = emptyList(), val typed: List<FoundTag> = emptyList())

/** Everything the results page draws. */
class SearchResults(
    val searched: Searched,
    val tab: SearchTab,
    val request: StoryListRequest?,
    val stories: ScreenState<Listed<StoryCardAnswer>>,
    val writers: ScreenState<Listed<FoundWriter>>,
    val together: ScreenState<Listed<FoundPostAnswer>>,
    val spaces: ScreenState<Listed<SpaceAnswer>>,
    val suggestion: String?,
    val failedTries: Int,
    val filterChoices: FilterChoices = FilterChoices(),
) {
    /** How many stories were found, or null while they are looked for. */
    val storyTotal: Int? get() = (stories as? ScreenState.Ready)?.value?.total
}

/** The filters of the stories found. */
internal fun SearchResults.filter(actions: SearchActions): StoryFilterState? =
    request?.let { StoryFilterState(it, filterChoices, actions.changeStories) }

/** Search, connected to the database. @param modifier size and padding from the frame. */
@Composable
fun SearchScreen(modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val notes = rememberDeviceNotes()
    val language = interfaceLanguage()
    val model = viewModel(key = "search-$language") { SearchViewModel(backend, notes, language) }
    val focus = LocalFocusManager.current
    val appleSearch = LocalAppleSearch.current
    // The keyboard goes once a search starts, so the results have the whole page.
    val search = { text: String ->
        if (model.search(text)) {
            focus.clearFocus()
            appleSearch?.started(text)
        }
    }
    val actions = searchActions(model.loader, LocalAppNavigator.current, search)
    val fieldActions = SearchFieldActions(type = model::type, search = { search(model.typed) }, clear = { model.type("") })
    val recent by model.loader.recent.terms.collectAsStateWithLifecycle()
    val trending by model.loader.trendingTags.collectAsStateWithLifecycle()
    val typedTags by model.loader.typedTags.collectAsStateWithLifecycle()

    val field = focusOnOpening(isFirstPage = model.typed.isEmpty())
    val words = SearchFieldWords(
        stringResource(Res.string.search__page__heading),
        stringResource(Res.string.appSearch__placeholder),
        stringResource(Res.string.search__page__tooShort),
    )
    ListPage(modifier.imePadding(), bar = { SearchHead(words, model.typed, model.isTooShort, fieldActions, field) }) {
        SearchPage(currentResults(model.loader), recent, actions, SearchTags(trending, typedTags))
    }
}

/** On Android the page opens with the keyboard up (board A07); an iPhone tab waits for a tap. */
@Composable
internal fun focusOnOpening(isFirstPage: Boolean): Modifier {
    val requester = remember { FocusRequester() }
    val opensKeyboard = LocalDrawsBackButton.current
    LaunchedEffect(Unit) { if (opensKeyboard && isFirstPage) requester.requestFocus() }
    return Modifier.focusRequester(requester)
}

/** The loader's calls as the page's actions. */
private fun searchActions(loader: SearchLoader, navigator: AppNavigator, search: (String) -> Unit) = SearchActions(
    searchFor = search,
    removeRecent = loader.recent::remove,
    openTab = loader::openTab,
    changeStories = loader.foundStories::show,
    tryAgain = loader::tryAgain,
    more = loader::loadMore,
    openStory = { navigator.open(AppRoute.Story(it)) },
    openWriter = { navigator.open(AppRoute.Writer(it)) },
    openSpace = { navigator.open(AppRoute.Space(it)) },
    openList = { kind, key -> navigator.open(AppRoute.StoryList(kind, key)) },
    browse = { navigator.open(AppRoute.Browse) },
    openClassics = { navigator.open(AppRoute.Classics) },
)

/** What the loader holds now, or null before a search. */
@Composable
private fun currentResults(loader: SearchLoader): SearchResults? {
    val searched by loader.searched.collectAsStateWithLifecycle()
    val tab by loader.tab.collectAsStateWithLifecycle()
    val request by loader.foundStories.request.collectAsStateWithLifecycle()
    val stories by loader.foundStories.state.collectAsStateWithLifecycle()
    val writers by loader.foundWriters.state.collectAsStateWithLifecycle()
    val together by loader.foundTogether.state.collectAsStateWithLifecycle()
    val spaces by loader.foundSpaces.state.collectAsStateWithLifecycle()
    val suggestion by loader.suggestion.collectAsStateWithLifecycle()
    val filterChoices by loader.filterChoices.collectAsStateWithLifecycle()
    val openList = when (tab) {
        SearchTab.Stories -> stories
        SearchTab.Writers -> writers
        SearchTab.Together -> together
        SearchTab.Spaces -> spaces
    }
    val failedTries = rememberFailedTries(openList)
    return searched?.let {
        SearchResults(it, tab, request, stories, writers, together, spaces, suggestion, failedTries, filterChoices)
    }
}

/**
 * The page under the field, with no database: what previews and tests draw.
 *
 * @param results what was found, or null for the first page.
 * @param recent the last searches, newest first.
 * @param tags the popular tags and the tags that match the field.
 */
@Composable
fun SearchPage(results: SearchResults?, recent: List<String>, actions: SearchActions, tags: SearchTags = SearchTags()) {
    val list = rememberLazyListState()
    // Another search, tab, filter or order starts at the top; coming back from a story doesn't.
    var shownBefore by remember { mutableStateOf(listOf(results?.searched, results?.tab, results?.request)) }
    val shownNow = listOf(results?.searched, results?.tab, results?.request)
    LaunchedEffect(shownNow) {
        if (shownNow != shownBefore) list.scrollToItem(0)
        shownBefore = shownNow
    }
    var isFilterOpen by rememberSaveable { mutableStateOf(false) }
    // Narrow tabs drop their counts, and then the Stories head says how many were found.
    var isCountOnTabs by remember { mutableStateOf(true) }
    PageList(list) {
        // While a word is being typed, the tags that match it come first.
        typedTagRows(tags.typed, actions)
        if (results == null) {
            searchStart(recent, tags.trending, actions)
        } else {
            searchResults(results, actions, { isFilterOpen = true }, isCountOnTabs, onTabsMeasured = { isCountOnTabs = it })
        }
    }
    val filter = results?.filter(actions) ?: return
    if (isFilterOpen) StoryFilterWindow(filter, results.storyTotal, onClose = { isFilterOpen = false })
}
