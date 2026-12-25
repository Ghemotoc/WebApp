/*
 * Browse: this week's featured story, then a shelf of each list and the genres of
 * cookbooks (APPS-HUB-5; S1-E16-18b; S1-E16-26; boards A04 and K06).
 * Who calls it: RouteScreen, for AppRoute.Browse.
 * What it calls next: BrowseViewModel; the lists, Classics and story pages through LocalAppNavigator.
 */
package tech.ghemotoc.ui.browse

import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.items
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.rules.groupedNumber
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.ActionCard
import tech.ghemotoc.ui.components.CardAction
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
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
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.StoryListRepository
import tech.ghemotoc.ui.stories.listTitle
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Keeps Browse while a story is open on top. */
class BrowseViewModel(backend: GhemotocBackend, language: String) : ViewModel() {
    private val repository = BrowseRepository(backend.calls, StoryListRepository(backend.calls, language), backend.genres)

    /** Loads the page. */
    val loader = PageLoader(viewModelScope, backend.session.signInState, repository::browse)
}

/** Browse, connected to the database. */
@Composable
fun BrowseScreen(modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val loader = viewModel(key = "browse-$language") { BrowseViewModel(backend, language) }.loader
    val state by loader.state.collectAsStateWithLifecycle()
    BrowsePage(state, onTryAgain = loader::tryAgain, modifier)
}

/** Browse for a given [state], with no database: what previews and tests draw. */
@Composable
fun BrowsePage(state: ScreenState<BrowseContent>, onTryAgain: () -> Unit, modifier: Modifier = Modifier) {
    val title = stringResource(Res.string.appSearch__browse)
    ListPage(modifier, bar = { ScreenTopBar(title) }) {
        ListPageState(state, title, onTryAgain, { ShelvesSkeleton() }) { content ->
            PageList {
                if (content.featured != null) item(key = "featured") { PageSection { FeaturedCard(content.featured) } }
                items(content.shelves, key = { it.request.kind.key }) { BrowseShelf(listTitle(it.request), it) }
                if (content.genres.isNotEmpty()) cookbookGenres(content.genres)
            }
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
        color = GhemotocTokens.colors.cardSky,
        languageCode = story.languageCode,
    )
}
