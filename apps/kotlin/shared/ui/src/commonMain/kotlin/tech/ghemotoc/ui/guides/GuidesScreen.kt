/*
 * The writing guides, area by area (S1-E16-27; boards A11 and W07).
 * Who calls it: RouteScreen for the route Guides: from the Write tab.
 * What it calls next: GuidesViewModel; the route Guide; the website for the Writers' hub.
 */
package tech.ghemotoc.ui.guides

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.RowTo
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.WebsiteWindow
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appGuides__hubOnWebsite
import tech.ghemotoc.ui.resources.guides__guides__crumbHub
import tech.ghemotoc.ui.resources.guides__guides__minutes
import tech.ghemotoc.ui.resources.guides__guides__minutesShort
import tech.ghemotoc.ui.resources.guides__guides__title
import tech.ghemotoc.ui.state.PageLoader
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The website's page with the prompts, the learning path and the live sessions. */
private const val HUB_PAGE = "/hub"

/** Keeps the guides while one is open over them. */
class GuidesViewModel(backend: GhemotocBackend, language: String) : ViewModel() {
    private val guides = GuidesRepository(backend.calls)

    /** The areas. Members and visitors read the same guides. */
    val loader = PageLoader(viewModelScope, backend.session.signInState) { guides.areas(language) }
}

/** The page. */
@Composable
fun GuidesScreen(modifier: Modifier = Modifier) {
    val navigator = LocalAppNavigator.current
    val loader = guidesLoader()
    val state by loader.state.collectAsStateWithLifecycle()
    var isHubOpen by rememberSaveable { mutableStateOf(false) }
    val title = stringResource(Res.string.guides__guides__title)
    ListPage(modifier, bar = { ScreenTopBar(title) }) {
        ListPageState(state, title, loader::tryAgain, { RowsSkeleton() }) { areas ->
            GuideList(areas, onOpen = { navigator.open(AppRoute.Guide(it.key)) }, onHub = { isHubOpen = true })
        }
    }
    if (isHubOpen) {
        WebsiteWindow(
            stringResource(Res.string.guides__guides__crumbHub),
            stringResource(Res.string.appGuides__hubOnWebsite),
            HUB_PAGE,
            onClose = { isHubOpen = false },
        )
    }
}

/** The guides in the app's own language. */
@Composable
internal fun guidesLoader(): PageLoader<List<GuideArea>> {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    return viewModel(key = "guides-$language") { GuidesViewModel(backend, language) }.loader
}

/** Each area's name over its guides, then the way to the Writers' hub. */
@Composable
private fun GuideList(areas: List<GuideArea>, onOpen: (Guide) -> Unit, onHub: () -> Unit) = PageList {
    areas.forEachIndexed { index, area ->
        item(key = "area-${area.key}") {
            PageSection(top = if (index == 0) GhemotocSpace.small else GhemotocSpace.section) { SectionTitle(filled(area.title)) }
        }
        pageRows(area.guides, key = { it.key }) { guide -> GuideRowView(guide) { onOpen(guide) } }
    }
    item(key = "hub") {
        PageSection(top = GhemotocSpace.section) {
            LastRow { SettingRow(stringResource(Res.string.guides__guides__crumbHub), onHub) }
        }
    }
}

/** A guide's name and its minutes. */
@Composable
internal fun GuideRowView(guide: Guide, onOpen: () -> Unit) {
    val minutes = guide.content.minutes
    val spoken = pluralStringResource(Res.plurals.guides__guides__minutes, minutes, minutes)
    val end = RowEnd(pluralStringResource(Res.plurals.guides__guides__minutesShort, minutes, minutes), spoken)
    RowTo(AppRoute.Guide(guide.key)) { ListRow(filled(guide.content.title), line = null, titleLook(), onOpen, end = end) }
}
