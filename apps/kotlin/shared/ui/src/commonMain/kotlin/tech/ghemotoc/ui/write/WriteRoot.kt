/*
 * The Write tab: the draft to go on with, and the member's stories (S1-E16-13; boards D01, D04, X51
 * and X51e of 23 Dec 2026).
 * Who calls it: TabRoot.
 * What it calls next: WriteViewModel; StoryList.kt for the card and the rows; the routes
 * StoryChapters, ChapterEditor, Prompts and Guides. A new story, its cover and its settings are made on the website.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PageTitle
import tech.ghemotoc.ui.components.PullToRefresh
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.TwoColumnPage
import tech.ghemotoc.ui.components.hasTwoColumns
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RefreshOnReturn
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__empty__body
import tech.ghemotoc.ui.resources.appWrite__empty__title
import tech.ghemotoc.ui.resources.appWrite__start__body
import tech.ghemotoc.ui.resources.appWrite__start__title
import tech.ghemotoc.ui.resources.common__nav__menu__writingGuides
import tech.ghemotoc.ui.resources.common__nav__write
import tech.ghemotoc.ui.resources.hub__promptsPage__pageTitle
import tech.ghemotoc.ui.resources.storyStats__title
import tech.ghemotoc.ui.resources.yourWriting__newStory
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The tab. @param modifier size and padding from the frame. */
@Composable
fun WriteRoot(modifier: Modifier = Modifier) {
    val signInState by LocalGhemotocBackend.current.session.signInState.collectAsState(SignInState.Checking)
    when (signInState) {
        // The saved session is read in a moment; nothing flashes meanwhile.
        SignInState.Checking -> ListPage(modifier, bar = { WriteTitle(canStart = false) }) {}
        SignInState.SignedOut -> ListPage(modifier, bar = { WriteTitle(canStart = false) }) { VisitorMessage() }
        SignInState.SignedIn -> WriterPage(modifier)
    }
}

/** The tab's name, with a plus for a new story. @param canStart false while there is nothing to add one to, or writing is off. */
@Composable
private fun WriteTitle(canStart: Boolean) {
    val browser = LocalUriHandler.current
    val plus: @Composable RowScope.() -> Unit = {
        IconButton(
            GhemotocIcons.Plus,
            stringResource(Res.string.yourWriting__newStory),
            onClick = { browser.openUri(WriterPages.NEW_STORY) },
        )
    }
    PageTitle(stringResource(Res.string.common__nav__write), buttons = plus.takeIf { canStart })
}

/** What the tab is for, and the ways in. */
@Composable
private fun VisitorMessage() {
    StartPage(foot = { Column { PromptsAndGuides() } }) {
        StartMessage(stringResource(Res.string.appWrite__start__title), stringResource(Res.string.appWrite__start__body)) { JoinOrLogIn() }
    }
}

/** The member's own page. */
@Composable
private fun WriterPage(modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "write") { WriteViewModel(backend) }
    val state by model.loader.state.collectAsStateWithLifecycle()
    val isRefreshing by model.loader.isRefreshing.collectAsStateWithLifecycle()
    RefreshOnReturn(model.loader)
    val content = (state as? ScreenState.Ready)?.value
    WithChapterNotice(model, modifier) {
        ListPage(
            Modifier,
            bar = { WriteTitle(canStart = content != null && content.off == null && content.stories.isNotEmpty()) },
            pull = PullToRefresh(isRefreshing, model.loader::refresh),
        ) {
            val name = stringResource(Res.string.common__nav__write)
            val kept = remember(state) { backend.writingDesk.keptDrafts() }
            // Without a connection the list can't load, but the texts on this device still open.
            val problem = (state as? ScreenState.Problem)?.problem
            if (problem != null && problem != DataProblem.SignedOut && kept.isNotEmpty()) {
                KeptTextsPage(kept, problem, model.loader::tryAgain)
            } else {
                ListPageState(state, name, model.loader::tryAgain, { WriteSkeleton() }, { JoinOrLogIn() }) { ReadyPage(it, model) }
            }
        }
    }
}

/** What fits the member: a first story, the list, or the list with chapters beside it. */
@Composable
private fun ReadyPage(content: WriteContent, model: WriteViewModel) {
    when {
        content.stories.isEmpty() -> StartPage(foot = { Column { PromptsAndGuides() } }) {
            if (content.off != null) WritingOffMessage(content.off) else NoStoriesYet()
        }
        hasTwoColumns(windowSize()) -> StoriesBesideChapters(content, model)
        else -> StoriesPage(content)
    }
}

/** Nothing written so far, and the button that starts a story on the website. */
@Composable
private fun NoStoriesYet() {
    val browser = LocalUriHandler.current
    StartMessage(stringResource(Res.string.appWrite__empty__title), stringResource(Res.string.appWrite__empty__body)) {
        ButtonGroup {
            MainButton(
                stringResource(Res.string.yourWriting__newStory),
                onClick = { browser.openUri(WriterPages.NEW_STORY) },
            )
        }
    }
}

/** The page on a phone. */
@Composable
private fun StoriesPage(content: WriteContent) {
    val navigator = LocalAppNavigator.current
    PageList {
        topOfPage(content)
        storyRows(content, selected = null) { navigator.open(AppRoute.StoryChapters(it)) }
        item(key = "links") { PageSection(top = GhemotocSpace.section) { WriterLinks() } }
    }
}

/** The stories at the side and the chosen one's chapters beside them (the foldable board). */
@Composable
private fun StoriesBesideChapters(content: WriteContent, model: WriteViewModel) {
    var chosen by rememberSaveable { mutableStateOf<String?>(null) }
    val story = content.stories.firstOrNull { it.slug == chosen } ?: content.stories.first()
    val chapters = rememberChapterList(story, model, canWrite = content.off == null)
    TwoColumnPage(
        head = {
            storyRows(content, selected = story.slug) { chosen = it }
            item(key = "links") { PageSection(top = GhemotocSpace.section) { WriterLinks() } }
        },
        rest = {
            topOfPage(content)
            item(key = "story") {
                PageSection(top = GhemotocSpace.section) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        SectionTitle(story.title, Modifier.weight(1f))
                        if (content.off == null) NewChapterButton(story, model)
                    }
                }
            }
            chaptersOf(chapters, hasTitle = false)
        },
    )
}

/** Why writing is off, or the draft to go on with; nothing when neither is so. */
private fun LazyListScope.topOfPage(content: WriteContent) {
    val draft = content.lastDraft
    if (content.off != null) {
        item(key = "off") {
            PageSection(top = GhemotocSpace.huge) { WritingOffMessage(content.off, Modifier.padding(bottom = GhemotocSpace.small)) }
        }
    } else if (draft != null) {
        item(key = "draft") { PageSection { LastDraftCard(draft.first, draft.second) } }
    }
}

/** The website's pages for a writer. */
@Composable
private fun WriterLinks() {
    val browser = LocalUriHandler.current
    Column {
        SettingRow(stringResource(Res.string.storyStats__title), onOpen = { browser.openUri(WriterPages.STATS) })
        PromptsAndGuides()
    }
}

/** The way to the writing prompts, then to the writing guides, always the last rows. */
@Composable
private fun PromptsAndGuides() {
    val navigator = LocalAppNavigator.current
    SettingRow(stringResource(Res.string.hub__promptsPage__pageTitle), onOpen = { navigator.open(AppRoute.Prompts()) })
    LastRow { SettingRow(stringResource(Res.string.common__nav__menu__writingGuides), onOpen = { navigator.open(AppRoute.Guides) }) }
}
