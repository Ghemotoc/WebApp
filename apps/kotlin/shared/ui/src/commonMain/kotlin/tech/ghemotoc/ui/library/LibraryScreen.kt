/*
 * Library, the second tab (APPS-LIB-1; boards C01, C08, X17, X18 and X19).
 * Who calls it: TabRoot, from both phones' frames.
 * What it calls next: LibraryViewModel; the shelf, list, story and chapter routes.
 *
 * Not drawn yet, because nothing would answer the tap: Find a story and the "add a story" place
 * (Search and the story page come first), stories kept offline, and Change in Settings.
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PageTitle
import tech.ghemotoc.ui.components.PullToRefresh
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.TabsRow
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.menu.LocalMenuShelves
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__lists
import tech.ghemotoc.ui.resources.appLibrary__newShelf
import tech.ghemotoc.ui.resources.library__tabs__history
import tech.ghemotoc.ui.resources.library__tabs__shelves
import tech.ghemotoc.ui.resources.library__title
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The Library's three parts. */
internal enum class LibraryPart(val title: StringResource) {
    Shelves(Res.string.library__tabs__shelves),
    Lists(Res.string.appLibrary__lists),
    History(Res.string.library__tabs__history),
}

/** What a tap in the Library can do. */
internal class LibraryActions(
    val open: (AppRoute) -> Unit,
    val makeShelf: () -> Unit,
    val tryAgain: () -> Unit,
)

/** The tab. @param modifier size and padding from the frame. */
@Composable
fun LibraryScreen(modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val model = viewModel(key = "library") { LibraryViewModel(backend) }
    val state by model.loader.state.collectAsStateWithLifecycle()
    val isRefreshing by model.loader.isRefreshing.collectAsStateWithLifecycle()
    var part by rememberSaveable { mutableStateOf(LibraryPart.Shelves) }
    var isMakingShelf by rememberSaveable { mutableStateOf(false) }

    // Back from a chapter or a shelf, the counts and places have moved on.
    RefreshOnReturn(model.loader)
    TellMenu(state)
    val actions = LibraryActions(
        open = navigator::open,
        makeShelf = {
            model.newShelf.startAgain()
            isMakingShelf = true
        },
        tryAgain = model.loader::tryAgain,
    )
    val title = stringResource(Res.string.library__title)
    // Without a shelf the button stands in the middle of the page instead.
    val hasShelves = ((state as? ScreenState.Ready)?.value as? LibraryContent.Member)?.shelves?.isNotEmpty() == true
    ListPage(
        modifier,
        bar = { PageTitle(title, action = if (hasShelves) ({ NewShelfButton(actions.makeShelf) }) else null) },
        pull = PullToRefresh(isRefreshing, model.loader::refresh),
    ) {
        ListPageState(state, title, actions.tryAgain, { LibrarySkeleton() }, { LibrarySignedOut() }) { content ->
            when (content) {
                is LibraryContent.Member -> MemberLibrary(content, part, onPick = { part = it }, actions)
                // Ready without a member is the visitor's page.
                else -> StartPage { LibrarySignedOut() }
            }
        }
    }
    if (isMakingShelf) NewShelfSheet(model.newShelf, onClose = { isMakingShelf = false })
}

/** A tablet's menu shows some of these shelves, so it learns what the Library just read. */
@Composable
private fun TellMenu(state: ScreenState<LibraryContent>) {
    val menu = LocalMenuShelves.current ?: return
    val shelves = ((state as? ScreenState.Ready)?.value as? LibraryContent.Member)?.shelves ?: return
    LaunchedEffect(menu, shelves) { menu.learn(shelves) }
}

/** The tabs of the Library and the part the member picked. */
@Composable
private fun MemberLibrary(
    member: LibraryContent.Member,
    part: LibraryPart,
    onPick: (LibraryPart) -> Unit,
    actions: LibraryActions,
) {
    val tabs = @Composable {
        PageSection { TabsRow(LibraryPart.entries.map { stringResource(it.title) }, part.ordinal, onPick = { onPick(LibraryPart.entries[it]) }) }
    }
    if (part == LibraryPart.Shelves && member.shelves.isEmpty()) {
        // No shelf yet: how to begin, in the middle of the room under the tabs.
        StartPage(above = tabs) { NoShelves(actions.makeShelf) }
    } else {
        PageList {
            item(key = "parts") { tabs() }
            memberPart(part, member, actions)
        }
    }
}

/** The part the member picked. */
private fun LazyListScope.memberPart(part: LibraryPart, member: LibraryContent.Member, actions: LibraryActions) {
    when (part) {
        LibraryPart.Shelves -> shelvesPart(member.shelves, actions)
        LibraryPart.Lists -> item(key = "lists") {
            PageSection { ListsPart(member.overview.counts, member.followed, actions.open) }
        }
        LibraryPart.History -> historyPart(member, actions.open)
    }
}

/** The round plus on the title's band. */
@Composable
private fun NewShelfButton(onClick: () -> Unit) {
    IconButton(GhemotocIcons.Plus, stringResource(Res.string.appLibrary__newShelf), onClick)
}

/** Grey blocks in the shape of the picker and two shelves. */
@Composable
private fun ColumnScope.LibrarySkeleton() {
    SkeletonBlock(Modifier.fillMaxWidth().height(GhemotocSize.button), RoundedCornerShape(GhemotocRadii.field))
    repeat(2) {
        Spacer(Modifier.height(GhemotocSpace.section))
        SkeletonBlock(Modifier.fillMaxWidth(0.5f).height(GhemotocSize.placeholderSectionTitle))
        Spacer(Modifier.height(GhemotocSpace.medium))
        SkeletonBlock(Modifier.fillMaxWidth().height(GhemotocSize.placeholderShelf), RoundedCornerShape(GhemotocRadii.card))
    }
}
