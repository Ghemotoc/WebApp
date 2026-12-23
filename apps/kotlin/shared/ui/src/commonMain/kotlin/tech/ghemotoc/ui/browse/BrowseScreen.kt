/*
 * Browse: a shelf of picks, the kinds of writing, trending stories and the classics (APPS-HUB-5;
 * board A04).
 * Who calls it: RouteScreen, for AppRoute.Browse.
 * What it calls next: BrowseViewModel; the lists, Classics and story pages through LocalAppNavigator.
 */
package tech.ghemotoc.ui.browse

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.lazy.LazyColumn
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
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.PageFoot
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionHeading
import tech.ghemotoc.ui.components.StatusBarStrip
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppNavigator
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSearch__browse
import tech.ghemotoc.ui.resources.appSearch__kinds
import tech.ghemotoc.ui.resources.common__shelf__viewMore
import tech.ghemotoc.ui.resources.discovery__lists__classics
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.PageLoader
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.StoryListRepository
import tech.ghemotoc.ui.stories.StoryRow
import tech.ghemotoc.ui.stories.StoryShelfContent
import tech.ghemotoc.ui.stories.TitleRow
import tech.ghemotoc.ui.stories.listTitle
import tech.ghemotoc.ui.stories.storyFacts
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Keeps Browse while a story is open on top. */
class BrowseViewModel(backend: GhemotocBackend, language: String) : ViewModel() {
    private val repository = BrowseRepository(StoryListRepository(backend.calls, language))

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
    val navigator = LocalAppNavigator.current
    val title = stringResource(Res.string.appSearch__browse)
    val failedTries = rememberFailedTries(state)
    Column(modifier.fillMaxSize().background(GhemotocTokens.colors.paper)) {
        StatusBarStrip()
        ScreenTopBar(title)
        LazyColumn(Modifier.fillMaxSize()) {
            // The kinds of writing need no database, so they are there in every state.
            when (state) {
                ScreenState.Loading, ScreenState.Empty -> {
                    kindsSection(navigator)
                    item(key = "loading") { PageSection { LoadingPlaceholder(title) { ShelvesSkeleton() } } }
                }
                is ScreenState.Problem -> {
                    kindsSection(navigator)
                    item(key = "problem") { PageSection { CouldNotLoad(state.problem, failedTries, onTryAgain) } }
                }
                is ScreenState.Ready -> browseSections(state.value, navigator)
            }
            item(key = "foot") { PageFoot() }
        }
    }
}

/** The page once it is there. */
private fun LazyListScope.browseSections(content: BrowseContent, navigator: AppNavigator) {
    if (content.picks.stories.isNotEmpty()) {
        item(key = "picks") { BrowseShelf(listTitle(content.picks.request), content.picks) }
    }
    kindsSection(navigator)
    trendingSection(content.trending, navigator)
    item(key = "classics") {
        PageSection(top = GhemotocSpace.section) {
            TitleRow(
                listTitle(StoryListKind.Classics),
                stringResource(Res.string.discovery__lists__classics),
                onOpen = { navigator.open(AppRoute.Classics) },
            )
        }
    }
}

/** "Kinds of writing" and its tiles. */
private fun LazyListScope.kindsSection(navigator: AppNavigator) = item(key = "kinds") {
    PageSection(top = GhemotocSpace.section) {
        Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
            SectionHeading(stringResource(Res.string.appSearch__kinds))
            KindTiles(onOpen = { navigator.open(AppRoute.StoryList(StoryListKind.Category, it)) })
        }
    }
}

/** The first trending stories as rows, and the way to the rest. */
private fun LazyListScope.trendingSection(trending: StoryShelfContent, navigator: AppNavigator) {
    if (trending.stories.isEmpty()) return
    item(key = "trending") { PageSection(top = GhemotocSpace.section) { SectionHeading(listTitle(StoryListKind.Trending)) } }
    items(trending.stories, key = { it.id }) { story ->
        PageSection(top = GhemotocSpace.none) {
            StoryRow(story, storyFacts(story), onOpen = { navigator.open(AppRoute.Story(story.slug)) })
        }
    }
    if (trending.hasMore) {
        item(key = "trending-more") {
            PageSection {
                QuietButton(
                    stringResource(Res.string.common__shelf__viewMore),
                    onClick = { navigator.openWholeList(trending.request) },
                )
            }
        }
    }
}
