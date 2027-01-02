/*
 * Classics: a shelf a language, one for the world, and the last ones added (APPS-HUB-5; S1-E16-18b;
 * board X10).
 * Who calls it: RouteScreen, for AppRoute.Classics.
 * What it calls next: ClassicsViewModel; the lists and story pages through LocalAppNavigator.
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
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppNavigator
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSearch__recentlyAdded
import tech.ghemotoc.ui.resources.discovery__classicsPage__shelf__world
import tech.ghemotoc.ui.state.PageLoader
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.StoryListRepository
import tech.ghemotoc.ui.stories.StoryRow
import tech.ghemotoc.ui.stories.listTitle
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.teamtexts.stringResource
import tech.ghemotoc.ui.theme.GhemotocSpace

/** Keeps Classics while a book is open on top. */
class ClassicsViewModel(backend: GhemotocBackend, language: String) : ViewModel() {
    private val repository = BrowseRepository(backend.calls, StoryListRepository(backend.calls, language), backend.genres, backend.popularPlaces)

    /** Loads the page. */
    val loader = PageLoader(viewModelScope, backend.session.signInState, repository::classics)
}

/** Classics, connected to the database. */
@Composable
fun ClassicsScreen(modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val loader = viewModel(key = "classics-$language") { ClassicsViewModel(backend, language) }.loader
    val state by loader.state.collectAsStateWithLifecycle()
    ClassicsPage(state, onTryAgain = loader::tryAgain, modifier)
}

/** Classics for a given [state], with no database: what previews and tests draw. */
@Composable
fun ClassicsPage(state: ScreenState<ClassicsContent>, onTryAgain: () -> Unit, modifier: Modifier = Modifier) {
    val navigator = LocalAppNavigator.current
    val title = listTitle(StoryListKind.Classics)
    ListPage(modifier, bar = { ScreenTopBar(title) }) {
        ListPageState(state, title, onTryAgain, { ShelvesSkeleton() }) { content ->
            PageList { classicsSections(content, navigator) }
        }
    }
}

/** The shelves, then the last ones added. */
private fun LazyListScope.classicsSections(content: ClassicsContent, navigator: AppNavigator) {
    items(content.shelves, key = { "shelf-${it.request.language}" }) { shelf ->
        // The shelf without one language holds the whole world's, so its list is every classic.
        val world = stringResource(Res.string.discovery__classicsPage__shelf__world)
        BrowseShelf(if (shelf.request.language == null) world else listTitle(shelf.request), shelf)
    }
    if (content.newest.isEmpty()) return
    item(key = "newest") {
        PageSection(top = GhemotocSpace.section) { SectionTitle(stringResource(Res.string.appSearch__recentlyAdded)) }
    }
    pageRows(content.newest, key = { "newest-${it.id}" }) { story ->
        StoryRow(story, meta = story.writer.shownName, onOpen = { navigator.open(AppRoute.Story(story.slug)) })
    }
}
