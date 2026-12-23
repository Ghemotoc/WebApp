/*
 * Home, the first tab (APPS-HUB-1; boards A01 signed in, X06 signed out, X39 loading and X40
 * could not load).
 * Who calls it: TabRoot, from both phones' frames.
 * What it calls next: HomeViewModel for the content; the story page and the reader through
 * LocalAppNavigator.
 *
 * Not drawn yet, because nothing would answer the tap: the Search and Inbox buttons, the
 * visitor's passage from a classic and the See all pages.
 */
package tech.ghemotoc.ui.home

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.intl.Locale
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.StatusBarStrip
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appHome__visitorTitle
import tech.ghemotoc.ui.resources.common__nav__home
import tech.ghemotoc.ui.signin.CheckSavedSession
import tech.ghemotoc.ui.theme.GhemotocTokens

/** What a tap on Home can do. */
class HomeActions(
    val openStory: (storySlug: String) -> Unit,
    val openChapter: (storySlug: String, chapterCode: String) -> Unit,
    val tryAgain: () -> Unit,
)

/** The app's two languages: English on an English phone, Romanian otherwise (Robert, 4 Dec 2026). */
internal fun interfaceLanguageFor(phoneLanguage: String): String = if (phoneLanguage == "en") "en" else "ro"

/**
 * Home, connected to the database.
 *
 * @param modifier size and padding from the frame.
 */
@Composable
fun HomeScreen(modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val language = interfaceLanguageFor(Locale.current.language)
    // One view model per language: another language has other stories.
    val loader = viewModel(key = "home-$language") { HomeViewModel(backend, language) }.loader
    val state by loader.state.collectAsStateWithLifecycle()
    val isRefreshing by loader.isRefreshing.collectAsStateWithLifecycle()

    // Home is the first tab, so a session saved last time is checked here.
    CheckSavedSession()

    // Back from a chapter, the Continue reading card has moved on.
    LifecycleResumeEffect(loader) {
        loader.refreshQuietly()
        onPauseOrDispose { }
    }
    val actions = HomeActions(
        openStory = { navigator.open(AppRoute.Story(it)) },
        openChapter = { slug, code -> navigator.open(AppRoute.Chapter(slug, code)) },
        tryAgain = loader::tryAgain,
    )
    HomePage(state, isRefreshing, onRefresh = loader::refresh, actions, modifier)
}

/** Home for a given [state], with no database: what previews and tests draw. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun HomePage(
    state: ScreenState<HomeContent>,
    isRefreshing: Boolean,
    onRefresh: () -> Unit,
    actions: HomeActions,
    modifier: Modifier = Modifier,
) {
    val isVisitor = state is ScreenState.Ready && state.value is HomeContent.Visitor
    val title = stringResource(if (isVisitor) Res.string.appHome__visitorTitle else Res.string.common__nav__home)
    Column(modifier.fillMaxSize().background(GhemotocTokens.colors.paper)) {
        StatusBarStrip()
        PullToRefreshBox(isRefreshing, onRefresh, Modifier.fillMaxSize()) {
            HomeList(state, title, actions)
        }
    }
}
