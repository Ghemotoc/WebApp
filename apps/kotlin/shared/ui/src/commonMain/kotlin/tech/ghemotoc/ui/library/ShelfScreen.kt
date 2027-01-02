/*
 * One bookshelf (APPS-LIB-1; boards C02, C02b and C02c).
 * Who calls it: RouteScreen, for the route Shelf.
 * What it calls next: ShelfViewModel; Edit shelf, the story page, the phone's share sheet and ReportSheet.
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.database.ReportableType
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.components.BarLink
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.EmptyPage
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.Notice
import tech.ghemotoc.ui.components.NoticeAction
import tech.ghemotoc.ui.components.sentenceUnderAppleTitle
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.menu.LocalMenuShelves
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.platform.rememberShareText
import tech.ghemotoc.ui.reporting.ReportSheet
import tech.ghemotoc.ui.reporting.ReportedItem
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appEmptyPages__headline__shelf
import tech.ghemotoc.ui.resources.appLibrary__edit
import tech.ghemotoc.ui.resources.appLibrary__emptyShelf
import tech.ghemotoc.ui.resources.appLibrary__moveToAnother
import tech.ghemotoc.ui.resources.appLibrary__moved
import tech.ghemotoc.ui.resources.appLibrary__openStory
import tech.ghemotoc.ui.resources.appLibrary__removeFrom
import tech.ghemotoc.ui.resources.appLibrary__removed
import tech.ghemotoc.ui.resources.appLibrary__undo
import tech.ghemotoc.ui.resources.library__lists__page__reportLabel
import tech.ghemotoc.ui.resources.library__lists__seenBy__onlyYou
import tech.ghemotoc.ui.resources.library__start__findStory
import tech.ghemotoc.ui.resources.library__title
import tech.ghemotoc.ui.resources.reading__storyPage__reportShort
import tech.ghemotoc.ui.resources.sharing__button__button
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace

/**
 * The page.
 *
 * @param shelfId which shelf.
 * @param modifier size and padding from the frame.
 */
@Composable
fun ShelfScreen(shelfId: String, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val model = viewModel(key = "shelf-$shelfId") { ShelfViewModel(backend, shelfId) }.model
    val state by model.loader.state.collectAsStateWithLifecycle()
    val isGone by model.isGone.collectAsStateWithLifecycle()
    var moving by remember { mutableStateOf<StoryCardAnswer?>(null) }
    var reported by remember { mutableStateOf<ShelfAnswer?>(null) }

    // Back from Edit shelf, the name or the stories may have changed, or the shelf is deleted.
    RefreshOnReturn(model.loader)
    // The bar gets its name and buttons once the shelf is there.
    val shelfNow = (state as? ScreenState.Ready)?.value?.shelf
    // A tablet's menu has the shelves opened last.
    val menu = LocalMenuShelves.current
    LaunchedEffect(isGone) {
        if (isGone) {
            menu?.gone(shelfId)
            navigator.back()
        }
    }
    LaunchedEffect(menu, shelfNow) { if (menu != null && shelfNow != null) menu.opened(shelfNow) }
    val isSignedOut = state == ScreenState.Problem(DataProblem.SignedOut)
    PushedPage(
        modifier,
        title = shelfNow?.name,
        hasMargins = !isSignedOut && shelfNow?.storyCount != 0,
        buttons = { shelfNow?.let { shelf -> ShelfButtons(shelfActions(shelf) { reported = it }) } },
    ) {
        if (isSignedOut) {
            LibrarySignedOut()
        } else {
            LibraryPage(state, stringResource(Res.string.library__title), model.loader::tryAgain, { ShelfSkeleton() }) {
                ShelfPage(it, model, onMove = { story -> moving = story })
            }
        }
        NoticeBar(model, Modifier.align(Alignment.BottomCenter))
    }
    moving?.let { story -> MoveSheet(story, model, onClose = { moving = null }) }
    reported?.let { shelf ->
        val label = stringResource(Res.string.library__lists__page__reportLabel, shelf.name)
        ReportSheet(ReportedItem(ReportableType.READING_LIST, shelf.id, label), onClose = { reported = null })
    }
}

/**
 * What the buttons in the bar do.
 *
 * @property share null for a private shelf: nobody else could open the link.
 * @property report null on the member's own shelf.
 * @property edit null on someone else's shelf.
 */
private class ShelfActions(val share: (() -> Unit)?, val report: (() -> Unit)?, val edit: (() -> Unit)?)

/** The buttons this reader gets on [shelf]. */
@Composable
private fun shelfActions(shelf: ShelfAnswer, onReport: (ShelfAnswer) -> Unit): ShelfActions {
    val navigator = LocalAppNavigator.current
    val browser = LocalUriHandler.current
    val shareText = rememberShareText()
    val signIn by LocalGhemotocBackend.current.session.signInState.collectAsState(SignInState.Checking)
    val report = {
        // Without an account, the website's form takes the report (DSA art. 16: anyone can report).
        if (signIn == SignInState.SignedIn) onReport(shelf) else browser.openUri("${GhemotocBrand.siteUrl}/report")
    }
    return ShelfActions(
        share = if (shelf.isPublic) ({ shareText("${GhemotocBrand.siteUrl}/library/lists/${shelf.id}") }) else null,
        report = if (shelf.isOwn) null else report,
        edit = if (shelf.isOwn) ({ navigator.open(AppRoute.EditShelf(shelf.id)) }) else null,
    )
}

/** The shelf's facts and its covers. */
@Composable
private fun ShelfPage(
    content: ShelfContent,
    model: ShelfModel,
    onMove: (StoryCardAnswer) -> Unit,
) {
    val navigator = LocalAppNavigator.current
    val shelf = content.shelf
    if (shelf.storyCount == 0) {
        return NoStories(shelf, onFind = { navigator.open(AppRoute.Browse) })
    }
    val openStory: (StoryCardAnswer) -> Unit = { navigator.open(AppRoute.Story(it.slug)) }
    val openWords = stringResource(Res.string.appLibrary__openStory)
    val moveWords = stringResource(Res.string.appLibrary__moveToAnother)
    val removeWords = stringResource(Res.string.appLibrary__removeFrom, shelf.name)
    StoryGrid(
        pile = content.pile,
        header = { ShelfHeader(shelf) },
        onOpen = openStory,
        menuLabel = moveWords,
        menuFor = { story ->
            // Someone else's public shelf is only for reading.
            if (!shelf.isOwn) {
                emptyList()
            } else {
                listOf(
                    CoverChoiceInMenu(openWords) { openStory(story) },
                    CoverChoiceInMenu(moveWords) { onMove(story) },
                    CoverChoiceInMenu(removeWords, isWarning = true) { model.remove(story) },
                )
            }
        },
        onMore = model::loadMore,
    )
}

/** Share, Report and Edit, those this reader gets. */
@Composable
private fun ShelfButtons(actions: ShelfActions) {
    actions.share?.let {
        IconButton(GhemotocIcons.Share, stringResource(Res.string.sharing__button__button), onClick = it)
    }
    actions.report?.let {
        IconButton(GhemotocIcons.Flag, stringResource(Res.string.reading__storyPage__reportShort), onClick = it)
    }
    actions.edit?.let { BarLink(stringResource(Res.string.appLibrary__edit), it) }
}

/** The facts. */
@Composable
private fun ShelfHeader(shelf: ShelfAnswer) {
    Column(Modifier.sentenceUnderAppleTitle().padding(top = GhemotocSpace.large)) {
        val onlyYou = if (shelf.isPublic) null else stringResource(Res.string.library__lists__seenBy__onlyYou)
        MetaText(metaLine(shelfFacts(shelf), onlyYou))
    }
}

/** No story on it: how one gets here, on the member's own shelf, and where to find one (board C02d). */
@Composable
private fun NoStories(shelf: ShelfAnswer, onFind: () -> Unit) {
    val line = if (shelf.isOwn) stringResource(Res.string.appLibrary__emptyShelf) else null
    EmptyPage(stringResource(Res.string.appEmptyPages__headline__shelf), line) {
        ButtonGroup { MainButton(stringResource(Res.string.library__start__findStory), onFind) }
    }
}

/** The bar at the foot: what happened, with Undo after a removal. */
@Composable
private fun NoticeBar(model: ShelfModel, modifier: Modifier) {
    val notice by model.notice.collectAsStateWithLifecycle()
    val removed = notice as? ShelfNotice.Removed
    val undo = removed?.let { NoticeAction(stringResource(Res.string.appLibrary__undo)) { model.undo(it) } }
    Notice(notice?.let { noticeWords(it) }, model::noticeShown, modifier, undo, event = notice)
}

/** What the bar says. */
@Composable
private fun noticeWords(notice: ShelfNotice): String = when (notice) {
    is ShelfNotice.Removed -> stringResource(Res.string.appLibrary__removed, notice.storyTitle, notice.shelfName)
    is ShelfNotice.Moved -> stringResource(Res.string.appLibrary__moved, notice.storyTitle, notice.shelfName)
    is ShelfNotice.Failed -> stringResource(notice.why.words)
}

/** Grey blocks in the shape of the name and two rows of covers. */
@Composable
private fun ColumnScope.ShelfSkeleton() {
    SkeletonBlock(Modifier.fillMaxWidth(0.6f).height(GhemotocSize.placeholderPageTitle))
    repeat(2) {
        Row(Modifier.fillMaxWidth().padding(top = GhemotocSpace.wide), horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
            repeat(3) { SkeletonBlock(Modifier.width(GhemotocSize.coverShelf).height(GhemotocSize.coverShelf * 1.5f)) }
        }
    }
}
