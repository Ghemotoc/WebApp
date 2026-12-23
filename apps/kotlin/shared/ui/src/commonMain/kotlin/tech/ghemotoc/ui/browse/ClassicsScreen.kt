/*
 * Classics: what they are, a shelf a language, and the way to every one (APPS-HUB-5; board X10).
 * Who calls it: RouteScreen, for AppRoute.Classics.
 * What it calls next: ClassicsViewModel; the lists and story pages through LocalAppNavigator.
 */
package tech.ghemotoc.ui.browse

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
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
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.StatusBarStrip
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppNavigator
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSearch__classicsNote
import tech.ghemotoc.ui.resources.appSearch__everyClassic
import tech.ghemotoc.ui.resources.discovery__classicsPage__shelf__world
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.PageLoader
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.StoryListRepository
import tech.ghemotoc.ui.stories.StoryListRequest
import tech.ghemotoc.ui.stories.listTitle
import tech.ghemotoc.ui.stories.storyCount
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Keeps Classics while a book is open on top. */
class ClassicsViewModel(backend: GhemotocBackend, language: String) : ViewModel() {
    private val repository = BrowseRepository(StoryListRepository(backend.calls, language))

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
    val failedTries = rememberFailedTries(state)
    Column(modifier.fillMaxSize().background(GhemotocTokens.colors.paper)) {
        StatusBarStrip()
        ScreenTopBar(title)
        LazyColumn(Modifier.fillMaxSize()) {
            item(key = "note") { PageSection { ClassicsNote() } }
            when (state) {
                ScreenState.Loading, ScreenState.Empty -> item(key = "loading") {
                    PageSection { LoadingPlaceholder(title) { ShelvesSkeleton() } }
                }
                is ScreenState.Problem -> item(key = "problem") {
                    PageSection { CouldNotLoad(state.problem, failedTries, onTryAgain) }
                }
                is ScreenState.Ready -> classicsSections(state.value, navigator)
            }
            item(key = "foot") { PageFoot() }
        }
    }
}

/** The shelves, then every classic. */
private fun LazyListScope.classicsSections(content: ClassicsContent, navigator: AppNavigator) {
    items(content.shelves, key = { "shelf-${it.request.language}" }) { shelf ->
        // The shelf without one language holds the whole world's.
        val world = stringResource(Res.string.discovery__classicsPage__shelf__world)
        BrowseShelf(if (shelf.request.language == null) world else listTitle(shelf.request), shelf)
    }
    item(key = "every") {
        PageSection(top = GhemotocSpace.section) {
            SettingRow(
                stringResource(Res.string.appSearch__everyClassic),
                onOpen = { navigator.openWholeList(StoryListRequest(StoryListKind.Classics)) },
                value = storyCount(content.total),
            )
        }
    }
}

/** What a classic is, in a flat box. */
@Composable
private fun ClassicsNote() {
    val colors = GhemotocTokens.colors
    Row(
        Modifier.fillMaxWidth().background(colors.surfaceBox, RoundedCornerShape(GhemotocRadii.card)).padding(GhemotocSpace.cardInside),
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
    ) {
        Icon(GhemotocIcons.Info, contentDescription = null, Modifier.size(GhemotocSize.iconLarge), tint = colors.heading)
        Text(
            stringResource(Res.string.appSearch__classicsNote),
            style = GhemotocText.body,
            color = colors.body,
        )
    }
}
