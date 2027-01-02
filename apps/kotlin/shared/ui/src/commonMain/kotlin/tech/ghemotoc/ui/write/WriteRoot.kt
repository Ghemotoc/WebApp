/*
 * The Write tab: the draft to go on with, and the member's stories (S1-E16-13; boards D01, D04, X51
 * and X51e of 23 Dec 2026). On a window of 1000 or wider the stories stand beside the editor (S1-E16-33).
 * Who calls it: TabRoot.
 * What it calls next: WriteViewModel; ConfirmEmailMessage for a visitor whose link is on its way; WritePanes on a wide window; StoryList.kt for the card and the rows; the routes
 * StoryChapters, ChapterEditor, Prompts and Guides; the window for a new story and the deleted ones (ownstory).
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DeletedStory
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.WritingDays
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.EmptyPage
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.OpenAloneWhenNarrow
import tech.ghemotoc.ui.components.PageLinks
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PageTitle
import tech.ghemotoc.ui.components.PullToRefresh
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.hasRoomForColumn
import tech.ghemotoc.ui.components.rememberOpenPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RefreshOnReturn
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.LocalIsMenuPage
import tech.ghemotoc.ui.ownstory.DeletedNotice
import tech.ghemotoc.ui.ownstory.NewStoryStarter
import tech.ghemotoc.ui.ownstory.RecentlyDeletedLink
import tech.ghemotoc.ui.ownstory.RecentlyDeletedRow
import tech.ghemotoc.ui.ownstory.rememberNewStory
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appEmptyPages__headline__write
import tech.ghemotoc.ui.resources.appEmptyPages__headline__writeVisitor
import tech.ghemotoc.ui.resources.appEmptyPages__line__write
import tech.ghemotoc.ui.resources.appWrite__characterNames
import tech.ghemotoc.ui.resources.appWrite__start__title
import tech.ghemotoc.ui.resources.atlas__words__numbers
import tech.ghemotoc.ui.resources.common__nav__menu__writingGuides
import tech.ghemotoc.ui.resources.common__nav__write
import tech.ghemotoc.ui.resources.hub__hub__writingDays__heading
import tech.ghemotoc.ui.resources.prompts__topic__back
import tech.ghemotoc.ui.resources.storyStats__title
import tech.ghemotoc.ui.resources.writing__allComments__heading
import tech.ghemotoc.ui.resources.yourWriting__newStory
import tech.ghemotoc.ui.signin.JoinFree
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The tab. @param modifier size and padding from the frame. */
@Composable
fun WriteRoot(modifier: Modifier = Modifier) {
    val signInState by LocalGhemotocBackend.current.session.signInState.collectAsState(SignInState.Checking)
    when (signInState) {
        // The saved session is read in a moment; nothing flashes meanwhile.
        SignInState.Checking -> ListPage(modifier, bar = { WriteTitle(newStory = null) }) {}
        SignInState.SignedOut -> ListPage(modifier, bar = { WriteTitle(newStory = null) }) { VisitorMessage() }
        SignInState.SignedIn -> WriterPage(modifier)
    }
}

/** The plus that starts a story. @param onOpen where the new story opens. */
@Composable
internal fun NewStoryButton(onOpen: (AppRoute) -> Unit = LocalAppNavigator.current::open) {
    PlusButton(rememberNewStory(onOpen = onOpen))
}

@Composable
private fun PlusButton(newStory: NewStoryStarter) {
    IconButton(
        GhemotocIcons.Plus,
        stringResource(Res.string.yourWriting__newStory),
        onClick = newStory.open,
    )
}

/** The tab's name, with a plus for a new story. @param newStory null while there is nothing to add one to, or writing is off. */
@Composable
private fun WriteTitle(newStory: NewStoryStarter?) {
    val plus: @Composable RowScope.() -> Unit = { newStory?.let { PlusButton(it) } }
    PageTitle(stringResource(Res.string.common__nav__write), buttons = plus.takeIf { newStory != null })
}

/** What the tab is for and the way in, or the link that waits in an inbox; then what is open to everybody. */
@Composable
private fun VisitorMessage() {
    val waitingLink = LocalGhemotocBackend.current.waitingLink
    // An app can stay open for weeks, so the 30 days are looked at here too.
    remember(waitingLink) { waitingLink.refresh() }
    val link by waitingLink.link.collectAsStateWithLifecycle()
    when (val waiting = link) {
        null -> EmptyPage(
            stringResource(Res.string.appEmptyPages__headline__writeVisitor),
            stringResource(Res.string.appWrite__start__title),
            links = { PageLinks { PromptsAndGuidesLinks() } },
        ) { JoinFree() }
        else -> StartPage {
            Column {
                ConfirmEmailMessage(waiting)
                PageLinks { PromptsAndGuidesLinks() }
            }
        }
    }
}

/** The member's own page: the stories beside the editor where there is room, else the stories alone. */
@Composable
private fun WriterPage(modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "write") { WriteViewModel(backend) }
    val state by model.loader.state.collectAsStateWithLifecycle()
    RefreshOnReturn(model.loader)
    val page = rememberOpenPage(first = null)
    val hasRoom = hasRoomForColumn()
    // Once a chapter is open it stays, whatever a later reading of the list answers.
    val route = page.route ?: (state as? ScreenState.Ready)?.value?.let(::firstPageOf)
    OpenAloneWhenNarrow(hasRoom, page)
    // Kept here, because the page under the window changes as soon as the first story is there.
    val newStory = rememberNewStory()
    Box(modifier) {
        if (hasRoom && route != null) {
            LaunchedEffect(route) { page.show(route) }
            // The tab's own page has nothing behind it, so its bar has no Back.
            CompositionLocalProvider(LocalIsMenuPage provides true) {
                WritePanes(model, route, page, Modifier, onEmpty = { page.show(null) })
            }
        } else {
            StoriesAlone(model, state, newStory)
        }
        DeletedNotice(Modifier.align(Alignment.BottomCenter))
    }
}

/** The page without a list beside it, as on a phone. */
@Composable
private fun StoriesAlone(model: WriteViewModel, state: ScreenState<WriteContent>, newStory: NewStoryStarter) {
    val backend = LocalGhemotocBackend.current
    val isRefreshing by model.loader.isRefreshing.collectAsStateWithLifecycle()
    val content = (state as? ScreenState.Ready)?.value
    WithChapterNotice(model, Modifier) {
        ListPage(
            Modifier,
            bar = { WriteTitle(newStory.takeIf { content != null && content.off == null && content.stories.isNotEmpty() }) },
            pull = PullToRefresh(isRefreshing, model.loader::refresh),
        ) {
            val name = stringResource(Res.string.common__nav__write)
            val kept = remember(state) { backend.writingDesk.keptDrafts() }
            // Without a connection the list can't load, but the texts on this device still open.
            val problem = (state as? ScreenState.Problem)?.problem
            if (problem != null && problem != DataProblem.SignedOut && kept.isNotEmpty()) {
                KeptTextsPage(kept, problem, model.loader::tryAgain)
            } else {
                ListPageState(state, name, model.loader::tryAgain, { WriteSkeleton() }, { StartPage { JoinOrLogIn() } }) { ReadyPage(it, newStory, model.loader::reloadAfterChange) }
            }
        }
    }
}

/** What fits the member: a first story, or the list. @param onSolved writing is on again. */
@Composable
private fun ReadyPage(content: WriteContent, newStory: NewStoryStarter, onSolved: () -> Unit) {
    when {
        content.stories.isEmpty() && content.off == null -> NoStoriesYet(content.deleted, newStory)
        content.stories.isEmpty() && content.off != null -> StartPage {
            Column {
                WritingOffMessage(content.off, onSolved = onSolved)
                NoStoriesLinks(content.deleted)
            }
        }
        else -> StoriesPage(content, onSolved)
    }
}

/** Nothing written so far, and the button that starts a story. */
@Composable
private fun NoStoriesYet(deleted: List<DeletedStory>, newStory: NewStoryStarter) {
    EmptyPage(
        stringResource(Res.string.appEmptyPages__headline__write),
        stringResource(Res.string.appEmptyPages__line__write),
        links = { NoStoriesLinks(deleted) },
    ) {
        ButtonGroup {
            MainButton(stringResource(Res.string.yourWriting__newStory), newStory.open)
        }
    }
}

/** What a member without a story can open: deleted stories, prompts and guides. */
@Composable
private fun NoStoriesLinks(deleted: List<DeletedStory>) = PageLinks {
    RecentlyDeletedLink(deleted)
    PromptsAndGuidesLinks()
}

/** The member's stories, one column on every device. */
@Composable
private fun StoriesPage(content: WriteContent, onSolved: () -> Unit) {
    val navigator = LocalAppNavigator.current
    PageList {
        topOfPage(content, onSolved)
        storyRows(content) { navigator.open(AppRoute.StoryChapters(it)) }
        item(key = "links") { PageSection(top = GhemotocSpace.section) { WriterLinks(content) } }
    }
}

/** Why writing is off, or the draft to go on with; nothing when neither is so. */
private fun LazyListScope.topOfPage(content: WriteContent, onSolved: () -> Unit) {
    val draft = content.lastDraft
    if (content.off != null) {
        item(key = "off") {
            PageSection(top = GhemotocSpace.huge) { WritingOffMessage(content.off, Modifier.padding(bottom = GhemotocSpace.small), onSolved = onSolved) }
        }
    } else if (draft != null) {
        item(key = "draft") { PageSection { LastDraftCard(draft.first, draft.second) } }
    }
}

/** How the stories are read, what readers wrote, the writing days, the deleted ones, the prompts, the names and the guides. */
@Composable
internal fun WriterLinks(content: WriteContent) {
    val navigator = LocalAppNavigator.current
    Column {
        SettingRow(stringResource(Res.string.storyStats__title), onOpen = { navigator.open(AppRoute.StoryStats()) })
        SettingRow(stringResource(Res.string.writing__allComments__heading), onOpen = { navigator.open(AppRoute.ReaderComments) })
        WritingDaysRow(content.writingDays)
        RecentlyDeletedRow(content.deleted)
        PromptsAndGuides()
    }
}

/** The way to the writing days, with "3 of 4" for a member with a target; gone while the team has switched them off. */
@Composable
private fun WritingDaysRow(days: WritingDays?) {
    if (days?.isWeekShown == false) return
    val navigator = LocalAppNavigator.current
    val target = days?.daysPerWeek
    SettingRow(
        stringResource(Res.string.hub__hub__writingDays__heading),
        onOpen = { navigator.open(AppRoute.WritingDays) },
        value = if (target == null) null else stringResource(Res.string.atlas__words__numbers, days.daysWritten, target),
    )
}

/** The way to the writing prompts, the names for characters and the writing guides, always the last rows. */
@Composable
private fun PromptsAndGuides() {
    val navigator = LocalAppNavigator.current
    SettingRow(stringResource(Res.string.prompts__topic__back), onOpen = { navigator.open(AppRoute.Prompts) })
    SettingRow(stringResource(Res.string.appWrite__characterNames), onOpen = { navigator.open(AppRoute.CharacterNames()) })
    LastRow { SettingRow(stringResource(Res.string.common__nav__menu__writingGuides), onOpen = { navigator.open(AppRoute.Guides) }) }
}

/** The same three ways on a page without stories, as small links (S1-E16-80). */
@Composable
private fun PromptsAndGuidesLinks() {
    val navigator = LocalAppNavigator.current
    LinkButton(stringResource(Res.string.prompts__topic__back), onClick = { navigator.open(AppRoute.Prompts) })
    LinkButton(stringResource(Res.string.appWrite__characterNames), onClick = { navigator.open(AppRoute.CharacterNames()) })
    LinkButton(stringResource(Res.string.common__nav__menu__writingGuides), onClick = { navigator.open(AppRoute.Guides) })
}
