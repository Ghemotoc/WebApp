/*
 * Home, the first tab (APPS-HUB-1; boards A01 signed in, X06 signed out, X39 loading and X40
 * could not load).
 * Who calls it: TabRoot, from both phones' frames.
 * What it calls next: HomeViewModel for the content; InboxCountViewModel for the Inbox count;
 * the story page and the reader through LocalAppNavigator.
 *
 * Not drawn yet, because nothing would answer the tap: the visitor's passage from a classic.
 */
package tech.ghemotoc.ui.home

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.text.intl.Locale
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.rules.appLanguageFor
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.PullToRefresh
import tech.ghemotoc.ui.continuing.LocalContinueReading
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.inbox.InboxCountViewModel
import tech.ghemotoc.ui.inbox.KeepInboxCounted
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.LocalHasSearchTab
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appHome__visitorTitle
import tech.ghemotoc.ui.resources.common__nav__home
import tech.ghemotoc.ui.signin.CheckSavedSession
import tech.ghemotoc.ui.stories.StoryListRequest

/**
 * What a tap on Home can do.
 *
 * @property continueChapter opens the chapter where the reader stopped.
 * @property openSearch null where Search has its own tab.
 */
class HomeActions(
    val openStory: (storySlug: String) -> Unit,
    val openChapter: (storySlug: String, chapterCode: String) -> Unit,
    val continueChapter: (storySlug: String, chapterCode: String) -> Unit,
    val openInbox: () -> Unit,
    val openSearch: (() -> Unit)?,
    val openTogether: () -> Unit,
    val openList: (StoryListRequest) -> Unit,
    val tips: HomeTipActions,
    val tryAgain: () -> Unit,
    val openStep: (AppRoute) -> Unit = {},
    val termsAccepted: () -> Unit = {},
)

/** The app's language for a page drawn in [pageLanguage]; English for a language the app doesn't have (S1-E18-15). */
internal fun interfaceLanguageFor(pageLanguage: String): String = appLanguageFor(listOf(pageLanguage))

/**
 * Home, connected to the database.
 *
 * @param modifier size and padding from the frame.
 */
@Composable
fun HomeScreen(modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val browser = LocalUriHandler.current
    val language = interfaceLanguageFor(Locale.current.language)
    // One view model per language: another language has other stories.
    val model = viewModel(key = "home-$language") { HomeViewModel(backend, language) }
    val loader = model.loader
    val state by loader.state.collectAsStateWithLifecycle()
    val isRefreshing by loader.isRefreshing.collectAsStateWithLifecycle()

    // Home is the first tab, so a session saved last time is checked here.
    CheckSavedSession()

    val inbox = viewModel { InboxCountViewModel(backend) }.inbox
    val inboxCount by inbox.count.collectAsStateWithLifecycle()
    KeepInboxCounted(inbox)

    // Back from a chapter, the Continue reading card has moved on.
    LifecycleResumeEffect(loader) {
        loader.refreshQuietly()
        onPauseOrDispose { }
    }
    // Home loaded, so the connection is back: the bar and the menu get their story too.
    val keeper = LocalContinueReading.current
    val hasLoaded = state is ScreenState.Ready
    LaunchedEffect(keeper, hasLoaded) { if (hasLoaded) keeper?.catchUp() }
    val actions = HomeActions(
        openStory = { navigator.open(AppRoute.Story(it)) },
        openChapter = { slug, code -> navigator.open(AppRoute.Chapter(slug, code)) },
        continueChapter = { slug, code -> navigator.open(AppRoute.Chapter(slug, code, atPlace = true)) },
        // The count is asked for again on return.
        openInbox = { navigator.open(AppRoute.Inbox) },
        // The iPhone's Search tab is always in sight; Android has the button.
        openSearch = if (LocalHasSearchTab.current) null else ({ navigator.open(AppRoute.Search) }),
        openTogether = { navigator.open(AppRoute.Together) },
        openList = { navigator.open(AppRoute.StoryList(it.kind, it.key, it.language)) },
        tips = HomeTipActions(
            openGenres = { navigator.open(AppRoute.Browse) },
            // Writing is on the website until the app has its own pages.
            openStorySettings = { browser.openUri("${GhemotocBrand.siteUrl}/write") },
            openStats = { navigator.open(AppRoute.StoryStats()) },
            hide = model::hideTips,
        ),
        tryAgain = loader::tryAgain,
        openStep = navigator::open,
        termsAccepted = model::termsAccepted,
    )
    HomePage(state, isRefreshing, inboxCount, onRefresh = loader::refresh, actions, modifier)
}

/**
 * Home for a given [state], with no database: what previews and tests draw.
 *
 * @param inboxCount new things in the Inbox, or null for a visitor, who has none.
 */
@Composable
fun HomePage(
    state: ScreenState<HomeContent>,
    isRefreshing: Boolean,
    inboxCount: Int?,
    onRefresh: () -> Unit,
    actions: HomeActions,
    modifier: Modifier = Modifier,
) {
    val isVisitor = state is ScreenState.Ready && state.value is HomeContent.Visitor
    val title = stringResource(if (isVisitor) Res.string.appHome__visitorTitle else Res.string.common__nav__home)
    ListPage(
        modifier,
        bar = { HomeBar(title, inboxCount, actions) },
        pull = PullToRefresh(isRefreshing, onRefresh),
    ) { HomeList(state, title, actions) }
}
