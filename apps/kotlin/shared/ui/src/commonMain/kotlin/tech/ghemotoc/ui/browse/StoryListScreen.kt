/*
 * One whole list of stories: Trending, a category, a tag, every classic (APPS-HUB-5; S1-E16-18b;
 * S1-E16-26; boards A05, C05 and K06b).
 * Who calls it: RouteScreen, for AppRoute.StoryList.
 * What it calls next: StoryListViewModel; the story page through LocalAppNavigator.
 */
package tech.ghemotoc.ui.browse

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.lazy.grid.GridItemSpan
import androidx.compose.foundation.lazy.grid.LazyGridScope
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.lazy.grid.itemsIndexed
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.flow.stateIn
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.Genre
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.LocalHasLineUnder
import tech.ghemotoc.ui.components.Notice
import tech.ghemotoc.ui.components.PageFoot
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.beginsHigher
import tech.ghemotoc.ui.components.columnMargin
import tech.ghemotoc.ui.components.countUnderAppleTitle
import tech.ghemotoc.ui.components.roomUnderAppleTitle
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.covers.coversForRow
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.platform.countryName
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSearch__storiesBy
import tech.ghemotoc.ui.resources.discovery__seeAll__clearFilters
import tech.ghemotoc.ui.resources.discovery__seeAll__empty
import tech.ghemotoc.ui.resources.discovery__seeAll__nothingMatches
import tech.ghemotoc.ui.state.Listed
import tech.ghemotoc.ui.state.MoreFoot
import tech.ghemotoc.ui.state.PagedLoader
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.stories.CookbookChipLine
import tech.ghemotoc.ui.stories.CountLine
import tech.ghemotoc.ui.stories.CoverColumns
import tech.ghemotoc.ui.stories.FilterChoicesLoader
import tech.ghemotoc.ui.stories.SortLink
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.StoryFilterState
import tech.ghemotoc.ui.stories.StoryFilterWindow
import tech.ghemotoc.ui.stories.StoryListHead
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.StoryListRepository
import tech.ghemotoc.ui.stories.StoryListRequest
import tech.ghemotoc.ui.stories.StoryRow
import tech.ghemotoc.ui.stories.foundCount
import tech.ghemotoc.ui.stories.hasCookbookChips
import tech.ghemotoc.ui.stories.listTitle
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.sortName
import tech.ghemotoc.ui.stories.storyFactsOfOneWriter
import tech.ghemotoc.ui.stories.storyGrid
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.teamtexts.stringResource
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSpace

/** Keeps a list, its filters and its pages while a story is open on top. */
class StoryListViewModel(backend: GhemotocBackend, language: String, first: StoryListRequest) : ViewModel() {
    private val repository = StoryListRepository(backend.calls, language)

    /** Loads the list a page at a time. */
    val loader = PagedLoader<StoryListRequest, StoryCardAnswer>(
        viewModelScope,
        backend.session.signInState,
        first,
        idOf = { it.id },
    ) { request, isMember, offset ->
        repository.page(request, isMember, offset).map { Listed(it.total, it.stories) }
    }

    /** The genre on a genre's page; null while its name is read, and when it can't be. */
    val genre: StateFlow<Genre?> = flow {
        if (first.kind != StoryListKind.Genre) return@flow
        val answer = backend.genres.all()
        if (answer is DataResult.Success) emit(answer.value.firstOrNull { it.slug == first.key })
    }.stateIn(viewModelScope, SharingStarted.Eagerly, null)

    /** Follow and the tags of a genre or a tag; null for every other list. */
    val topic: TopicLoader? =
        first.topic?.let { TopicLoader(viewModelScope, backend.session.signInState, backend.calls, it).apply { read() } }

    /** What the Filter window offers. */
    val filters = FilterChoicesLoader(
        viewModelScope,
        backend.moods,
        backend.calls,
        backend.popularPlaces.takeIf { first.kind == StoryListKind.Popular },
    )
}

/** What a tap on a list can do. */
class StoryListActions(
    val change: (StoryListRequest) -> Unit,
    val tryAgain: () -> Unit,
    val more: () -> Unit,
    val openStory: (storySlug: String) -> Unit,
    val readFilters: () -> Unit,
    val followTopic: (Boolean) -> Unit = {},
    val openTag: (tag: String) -> Unit = {},
)

/**
 * A list, connected to the database.
 *
 * @param kind which list.
 * @param listKey the category, the tag or the writer, for those lists.
 * @param onlyIn the one language to list, or null for the list's own rule.
 */
@Composable
fun StoryListScreen(kind: StoryListKind, listKey: String?, onlyIn: String?, modifier: Modifier = Modifier, mood: String? = null) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val language = interfaceLanguage()
    val first = StoryListRequest(kind, listKey, language = onlyIn, mood = mood)
    val model = viewModel(key = "list-$language-$first") { StoryListViewModel(backend, language, first) }
    val loader = model.loader
    val request by loader.request.collectAsStateWithLifecycle()
    val state by loader.state.collectAsStateWithLifecycle()
    val actions = StoryListActions(
        change = loader::show,
        tryAgain = loader::tryAgain,
        more = loader::loadMore,
        openStory = { navigator.open(AppRoute.Story(it)) },
        readFilters = model.filters::read,
        followTopic = { model.topic?.follow(it) },
        openTag = { navigator.open(AppRoute.StoryList(StoryListKind.Tag, it)) },
    )
    val choices by model.filters.choices.collectAsStateWithLifecycle()
    val genre by model.genre.collectAsStateWithLifecycle()
    val topic by (model.topic?.state ?: NoTopic).collectAsStateWithLifecycle()
    Box(modifier.fillMaxSize()) {
        StoryListPage(StoryFilterState(request ?: first, choices, loader::show), state, actions, Modifier, genre?.nameIn(language), topic)
        Notice(topicNoticeWords(topic?.notice), { model.topic?.noticeShown() }, Modifier.align(Alignment.BottomCenter))
    }
}

/** Every list but a genre's and a tag's has nothing to follow. */
private val NoTopic = MutableStateFlow<TopicState?>(null)

/**
 * The page for a given [state], with no database: what previews and tests draw.
 *
 * @param genreName a genre page's title.
 * @param topic Follow and the tags above the stories of a genre or a tag, or null.
 */
@Composable
internal fun StoryListPage(
    filter: StoryFilterState,
    state: ScreenState<Listed<StoryCardAnswer>>,
    actions: StoryListActions,
    modifier: Modifier = Modifier,
    genreName: String? = null,
    topic: TopicState? = null,
) {
    val request = filter.request
    val listed = (state as? ScreenState.Ready)?.value
    val title = genreName ?: pageTitle(request, listed?.items.orEmpty())
    var isFilterOpen by rememberSaveable { mutableStateOf(false) }
    val bar = @Composable {
        ScreenTopBar(title)
        // Outside the list, so that the chips stay while another list is read.
        if (request.hasCookbookChips) CookbookChipLine(request, filter.change)
    }
    ListPage(modifier, bar) {
        ListPageState(state, title, actions.tryAgain, { CoversSkeleton() }) { stories ->
            // Other filters are another list, so it starts at the top.
            key(request) {
                StoryListGrid(stories, filter, actions) {
                    ListHead(filter, stories.total, title, topic, actions) {
                        actions.readFilters()
                        isFilterOpen = true
                    }
                }
            }
        }
    }
    if (isFilterOpen) StoryFilterWindow(filter, listed?.total, onClose = { isFilterOpen = false })
}

/** The list's name; one writer's list names the writer. */
@Composable
private fun pageTitle(request: StoryListRequest, stories: List<StoryCardAnswer>): String {
    if (request.kind != StoryListKind.Writer) return listTitle(request)
    val writer = stories.firstOrNull()?.writer?.shownName ?: "@${request.key.orEmpty()}"
    return stringResource(Res.string.appSearch__storiesBy, writer)
}

/** The [head] with the count and the filters, then the stories. */
@Composable
private fun StoryListGrid(
    listed: Listed<StoryCardAnswer>,
    filter: StoryFilterState,
    actions: StoryListActions,
    head: @Composable () -> Unit,
) {
    val request = filter.request
    val stories = listed.items
    val covers = remember(stories) { coversForRow(stories.map { it.coverSource }) }
    // The words on a cover can't grow, so with large text the covers become rows.
    val isLarge = hasLargeText()
    // A cookbook's chips stand between the title and the list, so nothing moves up there.
    val room = if (request.hasCookbookChips) GhemotocSpace.none else roomUnderAppleTitle()
    BoxWithConstraints(Modifier.beginsHigher(room).fillMaxSize().windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))) {
        LazyVerticalGrid(
            columns = CoverColumns,
            modifier = Modifier.fillMaxSize(),
            contentPadding = columnMargin(maxWidth).let { side -> PaddingValues(start = side, top = room, end = side) },
            horizontalArrangement = Arrangement.SpaceBetween,
        ) {
            wholeLine("head") {
                val place = if (request.hasCookbookChips) Modifier else Modifier.countUnderAppleTitle(above = GhemotocSpace.tiny)
                Box(place.padding(top = GhemotocSpace.tiny)) { head() }
            }
            when {
                stories.isEmpty() -> wholeLine("none") { NothingListed(request, actions.change) }
                // One writer's covers would all name the same writer (board C05).
                request.kind == StoryListKind.Writer -> storyRows(stories, actions.openStory) { storyFactsOfOneWriter(it) }
                isLarge -> storyRows(stories, actions.openStory) { it.writer.shownName }
                else -> storyGrid(stories, covers, onOpen = { actions.openStory(it.slug) })
            }
            if (listed.hasMore) wholeLine("more") { MoreFoot(stories.size, listed.hasMoreFailed, actions.more) }
            wholeLine("foot") { PageFoot() }
        }
    }
}

/** How many, and Filter; one writer's stories are few, so their order is enough (board C05). */
@Composable
private fun ListHead(
    filter: StoryFilterState,
    total: Int,
    title: String,
    topicState: TopicState?,
    actions: StoryListActions,
    onOpenFilter: () -> Unit,
) {
    val request = filter.request
    val count = foundCount(total)
    val topic = request.topic
    when {
        request.kind == StoryListKind.Writer -> CountLine(count) { SortLink(request, filter.change) }
        // Popular says where: "1,240 stories · Sweden".
        request.kind == StoryListKind.Popular -> {
            val country = request.key?.let { countryName(it, interfaceLanguage()) }
            StoryListHead(filter, metaLine(count, country), onOpenFilter)
        }
        topic == null || topicState == null -> StoryListHead(filter, count, onOpenFilter)
        // Follow stands at the end of the count, so the filters get a line of their own, named by the order (board A06).
        else -> Column {
            TopicHead(topic, topicState, count, title, actions.followTopic, actions.openTag)
            StoryListHead(filter, stringResource(sortName(request.sort)), onOpenFilter)
        }
    }
}

/** The stories as rows, with no line under the last. @param facts the line under a title. */
private fun LazyGridScope.storyRows(
    stories: List<StoryCardAnswer>,
    onOpen: (String) -> Unit,
    facts: @Composable (StoryCardAnswer) -> String,
) = itemsIndexed(stories, key = { _, story -> story.id }, span = { _, _ -> GridItemSpan(maxLineSpan) }) { index, story ->
    CompositionLocalProvider(LocalHasLineUnder provides (index < stories.lastIndex)) {
        StoryRow(story, facts(story), onOpen = { onOpen(story.slug) })
    }
}

/** An item as wide as the grid. */
private fun LazyGridScope.wholeLine(name: String, content: @Composable () -> Unit) =
    item(key = name, span = { GridItemSpan(maxLineSpan) }) { content() }

/** An empty list; with filters on, the way to take them off. */
@Composable
private fun NothingListed(request: StoryListRequest, onChange: (StoryListRequest) -> Unit) {
    if (!request.isFiltered) {
        StartMessage(stringResource(Res.string.discovery__seeAll__empty), modifier = Modifier.padding(top = GhemotocSpace.section))
        return
    }
    StartMessage(stringResource(Res.string.discovery__seeAll__nothingMatches), modifier = Modifier.padding(top = GhemotocSpace.section)) {
        QuietButton(
            stringResource(Res.string.discovery__seeAll__clearFilters),
            onClick = { onChange(request.withoutFilters()) },
        )
    }
}

/** Grey covers in two lines of three. */
@Composable
private fun ColumnScope.CoversSkeleton() {
    repeat(2) {
        Row(
            Modifier.fillMaxWidth().padding(bottom = GhemotocSpace.section),
            horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.gridCovers),
        ) {
            repeat(3) {
                SkeletonBlock(Modifier.weight(1f).aspectRatio(2f / 3f), RoundedCornerShape(GhemotocRadii.cover))
            }
        }
    }
}
