/*
 * Library, the second tab (APPS-LIB-1; boards C01, C08, X17, X18 and X19).
 * Who calls it: TabRoot, from both phones' frames.
 * What it calls next: LibraryViewModel; the shelf, list, story and chapter routes.
 *
 * Not drawn yet, because nothing would answer the tap: Find a story and the "add a story" place
 * (Search and the story page come first), stories kept offline, and Change in Settings.
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PageTitle
import tech.ghemotoc.ui.components.StatusBarStrip
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__newShelf
import tech.ghemotoc.ui.resources.library__title
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens

/** What a tap in the Library can do. */
internal class LibraryActions(
    val open: (AppRoute) -> Unit,
    val makeShelf: () -> Unit,
    val tryAgain: () -> Unit,
)

/** The tab. @param modifier size and padding from the frame. */
@OptIn(ExperimentalMaterial3Api::class)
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
    val actions = LibraryActions(
        open = navigator::open,
        makeShelf = {
            model.newShelf.startAgain()
            isMakingShelf = true
        },
        tryAgain = model.loader::tryAgain,
    )
    Column(modifier.fillMaxSize().background(GhemotocTokens.colors.paper)) {
        StatusBarStrip()
        PullToRefreshBox(isRefreshing, model.loader::refresh, Modifier.fillMaxSize()) {
            LibraryList(state, part, onPick = { part = it }, actions)
        }
    }
    if (isMakingShelf) NewShelfSheet(model.newShelf, onClose = { isMakingShelf = false })
}

/** The scrolling page, always under its title, so the title never jumps while content loads. */
@Composable
private fun LibraryList(
    state: ScreenState<LibraryContent>,
    part: LibraryPart,
    onPick: (LibraryPart) -> Unit,
    actions: LibraryActions,
) {
    val title = stringResource(Res.string.library__title)
    val member = (state as? ScreenState.Ready)?.value as? LibraryContent.Member
    LazyColumn(Modifier.fillMaxSize()) {
        item(key = "title") {
            PageTitle(title, action = if (member == null) null else ({ NewShelfButton(actions.makeShelf) }))
        }
        if (member == null) {
            item(key = "state") {
                PageSection {
                    // Ready without a member is the visitor's page.
                    LibraryPage(state, title, actions.tryAgain, { LibrarySkeleton() }) { LibrarySignedOut() }
                }
            }
        } else {
            item(key = "parts") { PageSection { PartPicker(part, onPick) } }
            memberPart(part, member, actions)
        }
        item(key = "foot") { Spacer(Modifier.height(GhemotocSpace.section)) }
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
    IconButton(onClick) {
        Icon(
            GhemotocIcons.Plus,
            contentDescription = stringResource(Res.string.appLibrary__newShelf),
            tint = GhemotocTokens.colors.heading,
        )
    }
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
