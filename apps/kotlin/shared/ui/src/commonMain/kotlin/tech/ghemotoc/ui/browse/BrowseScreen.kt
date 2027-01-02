/*
 * Browse: this week's featured story, a shelf of each list, the genres of cookbooks and the writers
 * to follow (APPS-HUB-5; S1-E16-18b; S1-E16-26; S1-E16-116; boards A04 and K06).
 * Who calls it: RouteScreen, for AppRoute.Browse.
 * What it calls next: BrowseViewModel; the lists, Classics and story pages through LocalAppNavigator.
 */
package tech.ghemotoc.ui.browse

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.items
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import tech.ghemotoc.core.rules.groupedNumber
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.ActionCard
import tech.ghemotoc.ui.components.CardAction
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.Notice
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSearch__browse
import tech.ghemotoc.ui.resources.appSearch__read
import tech.ghemotoc.ui.resources.appSearch__readStory
import tech.ghemotoc.ui.resources.discovery__featured__label
import tech.ghemotoc.ui.resources.writing__genres__label
import tech.ghemotoc.ui.state.PageLoader
import tech.ghemotoc.ui.stories.PopularInLine
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.StoryListRepository
import tech.ghemotoc.ui.stories.StoryShelfContent
import tech.ghemotoc.ui.stories.listTitle
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.teamtexts.stringResource
import tech.ghemotoc.ui.theme.GhemotocSpace

/** Keeps Browse while a story is open on top. */
class BrowseViewModel(backend: GhemotocBackend, language: String) : ViewModel() {
    private val repository =
        BrowseRepository(backend.calls, StoryListRepository(backend.calls, language), backend.genres, backend.popularPlaces)

    /** Loads the page. */
    val loader = PageLoader(viewModelScope, backend.session.signInState, repository::browse)

    /** What a tap on the page changes. */
    val changes = BrowseChanges(viewModelScope, loader, backend, repository, language)
}

/** What a tap on Browse can do besides opening a page. */
class BrowseActions(
    val tryAgain: () -> Unit,
    val pickCountry: (String?) -> Unit = {},
    val follow: (handle: String, shouldFollow: Boolean) -> Unit = { _, _ -> },
)

/** Browse, connected to the database. */
@Composable
fun BrowseScreen(modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val model = viewModel(key = "browse-$language") { BrowseViewModel(backend, language) }
    val state by model.loader.state.collectAsStateWithLifecycle()
    val notice by model.changes.notice.collectAsStateWithLifecycle()
    Box(modifier.fillMaxSize()) {
        BrowsePage(state, BrowseActions(model.loader::tryAgain, model.changes::pickCountry, model.changes::follow))
        Notice(browseNoticeWords(notice), model.changes::noticeShown, Modifier.align(Alignment.BottomCenter))
    }
}

/** Browse for a given [state], with no database: what previews and tests draw. */
@Composable
fun BrowsePage(state: ScreenState<BrowseContent>, actions: BrowseActions, modifier: Modifier = Modifier) {
    val title = stringResource(Res.string.appSearch__browse)
    ListPage(modifier, bar = { ScreenTopBar(title) }) {
        ListPageState(state, title, actions.tryAgain, { ShelvesSkeleton() }) { content ->
            PageList {
                if (content.featured != null) item(key = "featured") { PageSection { FeaturedCard(content.featured) } }
                // New and rising writers stand after Classics and before the cookbooks, as on the website.
                val (cookbooks, shelves) = content.shelves.partition { it.request.kind == StoryListKind.Cookbooks }
                shelves(shelves, content.popularCountries, actions.pickCountry)
                risingWriters(content.writers.rising, actions.follow)
                shelves(cookbooks)
                if (content.genres.isNotEmpty()) cookbookGenres(content.genres)
                writersToFollow(content.writers.toFollow, actions.follow)
            }
        }
    }
}

/** Shelves under each other; Popular has its country under its name when there are [countries] to choose from. */
private fun LazyListScope.shelves(shelves: List<StoryShelfContent>, countries: List<String> = emptyList(), onPick: (String?) -> Unit = {}) =
    items(shelves, key = { it.request.kind.address }) { shelf ->
        BrowseShelf(listTitle(shelf.request), shelf) {
            if (shelf.request.kind == StoryListKind.Popular && countries.isNotEmpty()) {
                PopularInLine(countries, shelf.request.key, onPick, Modifier.padding(horizontal = GhemotocSpace.pageMargin))
            }
        }
    }

/** Cookery and the genres beside it, each with how many books it holds (board K06). */
private fun LazyListScope.cookbookGenres(genres: List<GenreCount>) {
    item(key = "genres") { PageSection { SectionTitle(stringResource(Res.string.writing__genres__label)) } }
    pageRows(genres, key = { it.genre.slug }) { (genre, books) ->
        val navigator = LocalAppNavigator.current
        SettingRow(
            genre.nameIn(interfaceLanguage()),
            onOpen = { navigator.open(AppRoute.StoryList(StoryListKind.Genre, genre.slug)) },
            value = groupedNumber(books, interfaceLanguage()),
        )
    }
}

/** The team's story of the week. */
@Composable
private fun FeaturedCard(story: StoryCardAnswer) {
    val navigator = LocalAppNavigator.current
    ActionCard(
        story.title,
        facts = metaLine(stringResource(Res.string.discovery__featured__label), story.writer.shownName),
        action = CardAction(
            stringResource(Res.string.appSearch__read),
            stringResource(Res.string.appSearch__readStory, story.title),
        ) { navigator.open(AppRoute.Story(story.slug)) },
        languageCode = story.languageCode,
    )
}
