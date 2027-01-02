/*
 * The member's spaces and the ones to join, and the search among them (S1-E16-24; boards F06 and
 * W02).
 * Who calls it: RouteScreen, for the routes Spaces and SpaceSearch.
 * What it calls next: a space's page; the website for a new space.
 */
package tech.ghemotoc.ui.spaces

import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.items
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.LifecycleStartEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.forums.spaceTile
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.components.CenteredHint
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.WebsiteWindow
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.forums.newCountWords
import tech.ghemotoc.ui.forums.resultCount
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appForums__noSpaces
import tech.ghemotoc.ui.resources.appForums__onWebsite
import tech.ghemotoc.ui.resources.appForums__searchSpaces
import tech.ghemotoc.ui.resources.appForums__spacesOnWebsite
import tech.ghemotoc.ui.resources.appForums__spacesToJoin
import tech.ghemotoc.ui.resources.forums__search__tooShort
import tech.ghemotoc.ui.resources.spaces__create
import tech.ghemotoc.ui.resources.spaces__list__joined
import tech.ghemotoc.ui.resources.spaces__title
import tech.ghemotoc.ui.search.NothingFound
import tech.ghemotoc.ui.search.SearchFieldWords
import tech.ghemotoc.ui.search.TypedSearch
import tech.ghemotoc.ui.search.TypedSearchBar
import tech.ghemotoc.ui.search.foundItems
import tech.ghemotoc.ui.state.PageLoader
import tech.ghemotoc.ui.state.PagedLoader
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace

/** A space the member is in. @property newCount how many of its threads hold something new. */
class JoinedRow(val space: SpaceAnswer, val newCount: Int)

/** Reads the member's spaces and what is new in them side by side. */
suspend fun readJoined(spaces: SpaceRepository): DataResult<List<JoinedRow>> = coroutineScope {
    val newCounts = async { spaces.newCounts() }
    spaces.joined().map { joined -> joined.map { JoinedRow(it, newCounts.await()[it.forumSlug] ?: 0) } }
}

/** Keeps the lists while a space is open on top or the phone turns. */
class SpacesViewModel(backend: GhemotocBackend) : ViewModel() {
    private val spaces = SpaceRepository(backend.calls)

    /** The spaces this member is in; none for a visitor. */
    val joined = PageLoader(viewModelScope, backend.session.signInState) { isMember ->
        if (isMember) readJoined(spaces) else DataResult.Success(emptyList())
    }

    /** The other open spaces. */
    val others = PagedLoader<Unit, SpaceAnswer>(
        viewModelScope,
        backend.session.signInState,
        first = Unit,
        idOf = { it.id },
    ) { _, _, offset ->
        spaces.others(offset)
    }
}

/** The page. @param modifier size and padding from the frame. */
@Composable
fun SpacesScreen(modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val model = viewModel(key = "spaces") { SpacesViewModel(backend) }
    val joined by model.joined.state.collectAsStateWithLifecycle()
    val others by model.others.state.collectAsStateWithLifecycle()
    val failedTries = rememberFailedTries(others)
    var isMaking by rememberSaveable { mutableStateOf(false) }
    val title = stringResource(Res.string.spaces__title)
    // Joining or leaving a space changes both lists, so they are read again on return.
    LifecycleStartEffect(model) {
        model.joined.refreshQuietly()
        onStopOrDispose { }
    }
    ListPage(
        modifier,
        bar = {
            ScreenTopBar(title) {
                val name = stringResource(Res.string.appForums__searchSpaces)
                IconButton(GhemotocIcons.Search, name, { navigator.open(AppRoute.SpaceSearch) })
            }
        },
    ) {
        val open = { space: SpaceAnswer -> navigator.open(AppRoute.Space(space.slug)) }
        PageList {
            joinedSpaces((joined as? ScreenState.Ready)?.value.orEmpty(), open)
            item(key = "others-title") {
                PageSection(top = GhemotocSpace.section) { SectionTitle(stringResource(Res.string.appForums__spacesToJoin)) }
            }
            foundItems(
                others,
                failedTries,
                "others",
                model.others::tryAgain,
                model.others::loadMore,
                title,
                { NoOtherSpaces() },
            ) { listed ->
                pageRows(listed.items, key = { "other-${it.slug}" }) { SpaceRow(it) { open(it) } }
            }
            item(key = "make") {
                PageSection(top = GhemotocSpace.section) {
                    LastRow {
                        val where = stringResource(Res.string.appForums__onWebsite)
                        SettingRow(stringResource(Res.string.spaces__create), { isMaking = true }, value = where)
                    }
                }
            }
        }
    }
    if (isMaking) MakeSpaceWindow(onClose = { isMaking = false })
}

/** The spaces the member is in. */
private fun LazyListScope.joinedSpaces(joined: List<JoinedRow>, open: (SpaceAnswer) -> Unit) {
    if (joined.isEmpty()) return
    item(key = "joined-title") { PageSection { SectionTitle(stringResource(Res.string.spaces__list__joined)) } }
    pageRows(joined, key = { "joined-${it.space.slug}" }) {
        SettingRow(it.space.name, { open(it.space) }, value = newCountWords(it.newCount), tile = spaceTile(it.space))
    }
}

@Composable
private fun NoOtherSpaces() = CenteredHint(stringResource(Res.string.appForums__noSpaces))

/** A space to join: its name, who it is for and how many are in it. */
@Composable
internal fun SpaceRow(space: SpaceAnswer, onOpen: () -> Unit) {
    val tile = spaceTile(space)
    ListRow(space.name, spaceFacts(space), titleLook(), onOpen, before = tile.content, lineStart = tile.lineStart)
}

/** Spaces are made on the website: opens it, or sends its address to another device (board W02). */
@Composable
private fun MakeSpaceWindow(onClose: () -> Unit) = WebsiteWindow(
    stringResource(Res.string.spaces__create),
    stringResource(Res.string.appForums__spacesOnWebsite),
    NEW_SPACE,
    onClose,
)

/** Where a space is made on the website. */
private const val NEW_SPACE = "/spaces/new"

/** Keeps the search while a space is open on top. */
class SpaceSearchViewModel(backend: GhemotocBackend) : ViewModel() {
    private val spaces = SpaceRepository(backend.calls)

    /** The spaces found. */
    val found = PagedLoader<String, SpaceAnswer>(viewModelScope, backend.session.signInState, idOf = { it.id }) { words, _, offset ->
        spaces.search(words, offset)
    }

    /** The field. */
    val search = TypedSearch(found::show)
}

/** Search in the spaces. @param modifier size and padding from the frame. */
@Composable
fun SpaceSearchScreen(modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val model = viewModel(key = "space-search") { SpaceSearchViewModel(backend) }
    val state by model.found.state.collectAsStateWithLifecycle()
    val searched by model.found.request.collectAsStateWithLifecycle()
    val failedTries = rememberFailedTries(state)
    val name = stringResource(Res.string.appForums__searchSpaces)
    val words = SearchFieldWords(name, name, stringResource(Res.string.forums__search__tooShort))
    ListPage(modifier.imePadding(), bar = { TypedSearchBar(model.search, words) }) {
        val term = searched ?: return@ListPage
        PageList {
            foundItems(state, failedTries, "spaces", model.found::tryAgain, model.found::loadMore, name, { NothingFound(term) }) { listed ->
                item(key = "count") { PageSection { HintLine(resultCount(listed.total)) } }
                pageRows(listed.items, key = { it.slug }) { space -> SpaceRow(space) { navigator.open(AppRoute.Space(space.slug)) } }
            }
        }
    }
}
