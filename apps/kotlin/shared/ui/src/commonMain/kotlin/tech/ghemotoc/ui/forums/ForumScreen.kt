/*
 * One forum (S1-E16-24; boards F03, F03b and F03d).
 * Who calls it: RouteScreen, for the route Forum.
 * What it calls next: a thread, NewThreadWindow, the search of this forum, and the rules.
 */
package tech.ghemotoc.ui.forums

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.components.BarMenu
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.EmptyPage
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.LineUnderBar
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.MenuLine
import tech.ghemotoc.ui.components.Notice
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.openSitePage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appEmptyPages__headline__forum
import tech.ghemotoc.ui.resources.appForums__forumRules
import tech.ghemotoc.ui.resources.appForums__searchThisForum
import tech.ghemotoc.ui.resources.common__nav__menu__forums
import tech.ghemotoc.ui.resources.forums__forum__notFound
import tech.ghemotoc.ui.resources.forums__header__newThread
import tech.ghemotoc.ui.resources.forums__rules__first
import tech.ghemotoc.ui.resources.forums__rules__guidelines
import tech.ghemotoc.ui.resources.forums__rules__second
import tech.ghemotoc.ui.resources.forums__rules__third
import tech.ghemotoc.ui.resources.forums__unread__mark
import tech.ghemotoc.ui.resources.forums__unread__markFailed
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The windows a forum can open. */
private enum class ForumWindow { NewThread, Rules }

/** The page. @param slug the forum's address. @param modifier size and padding from the frame. */
@Composable
fun ForumScreen(slug: String, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val language = interfaceLanguage()
    val model = viewModel(key = "forum-$slug-$language") { ForumViewModel(backend, language, slug) }
    val state by model.page.state.collectAsStateWithLifecycle()
    val signIn by backend.session.signInState.collectAsStateWithLifecycle(SignInState.Checking)
    var window by rememberSaveable { mutableStateOf<ForumWindow?>(null) }
    var hasFailed by remember { mutableStateOf(false) }

    val page = (state as? ScreenState.Ready)?.value
    val isMember = signIn == SignInState.SignedIn
    // A thread needs somebody to answer to, so a visitor logs in first.
    val startThread = { if (isMember) window = ForumWindow.NewThread else navigator.open(AppRoute.LogIn) }
    Box(modifier) {
        ListPage(
            Modifier,
            bar = {
                ScreenTopBar(page?.forum?.name) {
                    if (page != null) {
                        ForumButtons(page.forum, model.list, isMember, onFailed = { hasFailed = true }) {
                            if (it == ForumWindow.NewThread) startThread() else window = it
                        }
                    }
                }
            },
        ) {
            if (state == ScreenState.Problem(DataProblem.NotFound)) {
                StartPage { StartMessage(stringResource(Res.string.forums__forum__notFound), isWholePage = true) }
            } else {
                val name = stringResource(Res.string.common__nav__menu__forums)
                ListPageState(state, name, model.page::tryAgain, { RowsSkeleton() }) { shown ->
                    ForumList(shown, model.list, onNewThread = startThread)
                }
            }
        }
        val words = if (hasFailed) stringResource(Res.string.forums__unread__markFailed) else null
        Notice(words, { hasFailed = false }, Modifier.align(Alignment.BottomCenter))
    }
    ForumWindows(window, page, onClose = { window = null })
}

/** The window that is open, if one is. */
@Composable
private fun ForumWindows(window: ForumWindow?, page: ForumPage?, onClose: () -> Unit) {
    when (window) {
        null -> Unit
        ForumWindow.Rules -> ForumRulesWindow(onClose)
        ForumWindow.NewThread -> if (page != null) NewThreadWindow(ThreadPlace.InForum(page.forum.slug, page.forum.name), onClose)
    }
}

/** The plus that starts a thread, and the dots. A category holds forums, not threads. */
@Composable
private fun ForumButtons(
    forum: ForumRow,
    list: ThreadListLoader,
    isMember: Boolean,
    onFailed: () -> Unit,
    open: (ForumWindow) -> Unit,
) {
    val navigator = LocalAppNavigator.current
    val state by list.threads.state.collectAsStateWithLifecycle()
    val hasThreads = (state as? ScreenState.Ready)?.value?.items?.isNotEmpty() == true
    // An empty forum has the button at the foot of the page instead (board F03d).
    if (!forum.isCategory && hasThreads) {
        IconButton(GhemotocIcons.Plus, stringResource(Res.string.forums__header__newThread), { open(ForumWindow.NewThread) })
    }
    BarMenu { close ->
        if (isMember && hasThreads) {
            MenuLine(stringResource(Res.string.forums__unread__mark), close) { list.markAllRead(onFailed) }
        }
        MenuLine(stringResource(Res.string.appForums__forumRules), close) { open(ForumWindow.Rules) }
        if (!forum.isCategory) MenuLine(stringResource(Res.string.appForums__searchThisForum), close) {
            navigator.open(AppRoute.ForumSearch(forum.slug))
        }
    }
}

/** What the forum is for, the forums in it and its threads. */
@Composable
private fun ForumList(page: ForumPage, list: ThreadListLoader, onNewThread: () -> Unit) {
    val navigator = LocalAppNavigator.current
    val state by list.threads.state.collectAsStateWithLifecycle()
    val order by list.threads.request.collectAsStateWithLifecycle()
    val failedTries = rememberFailedTries(state)
    val actions = ThreadListActions(
        open = {
            list.opened(it.number)
            navigator.open(AppRoute.Thread(it.number))
        },
        startThread = onNewThread,
        order = list.threads::show,
        tryAgain = list.threads::tryAgain,
        more = list.threads::loadMore,
    )
    val hasNone = (state as? ScreenState.Ready)?.value?.items?.isEmpty() == true
    if (hasNone && page.inside.isEmpty() && !page.forum.isCategory) {
        // An empty forum: only the big words and the button for its first thread (board F03d).
        // The drawing leaves out what the forum is for; the line comes with the first thread.
        return EmptyPage(stringResource(Res.string.appEmptyPages__headline__forum)) {
            ButtonGroup { MainButton(stringResource(Res.string.forums__header__newThread), onNewThread) }
        }
    }
    PageList(startsWithLine = page.forum.description.isNotBlank()) {
        if (page.forum.description.isNotBlank()) item(key = "about") {
            LineUnderBar(page.forum.description)
        }
        pageRows(page.inside, key = { "forum-${it.slug}" }) { inside ->
            val isBesideTiles = page.inside.any { it.level == FORUM_LEVEL }
            ForumLine(inside, isBesideTiles) { navigator.open(AppRoute.Forum(inside.slug)) }
        }
        if (!page.forum.isCategory) threadRows(state, order ?: ThreadOrder.Latest, failedTries, actions)
    }
}

/** The rules in short, and the way to the whole of the guidelines. */
@Composable
private fun ForumRulesWindow(onClose: () -> Unit) {
    val openSite = openSitePage()
    WindowPage(stringResource(Res.string.appForums__forumRules), onClose) {
        NumberedLines(
            listOf(
                stringResource(Res.string.forums__rules__first),
                stringResource(Res.string.forums__rules__second),
                stringResource(Res.string.forums__rules__third),
            ),
        )
        LinkButton(stringResource(Res.string.forums__rules__guidelines), { openSite("/legal/guidelines") })
    }
}

/** Rules under each other, each with its number. */
@Composable
internal fun NumberedLines(lines: List<String>) {
    Column(Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        lines.forEachIndexed { index, line ->
            Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
                Text("${index + 1}.", style = GhemotocText.body, color = GhemotocTokens.colors.meta)
                Text(line, Modifier.weight(1f), style = GhemotocText.body, color = GhemotocTokens.colors.body)
            }
        }
    }
}
