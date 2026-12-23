/*
 * Together: what is new, the forums and the member's spaces (S1-E16-24; boards F01 and F01b).
 * Who calls it: RouteScreen, for the route Together, which Home's row opens.
 * What it calls next: a thread at its first new post, a forum, a space, and the searches.
 */
package tech.ghemotoc.ui.forums

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel

import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.LocalHasLineUnder
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PullToRefresh
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.AppNavigator
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.openSitePage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appForums__findSpace
import tech.ghemotoc.ui.resources.common__nav__menu__forums
import tech.ghemotoc.ui.resources.spaces__title
import tech.ghemotoc.ui.resources.common__nav__together
import tech.ghemotoc.ui.resources.forums__newForYou__count
import tech.ghemotoc.ui.resources.forums__newForYou__heading
import tech.ghemotoc.ui.resources.forums__search__title
import tech.ghemotoc.ui.resources.messages__list__new
import tech.ghemotoc.ui.resources.spaces__joinClassLink
import tech.ghemotoc.ui.state.RepeatWhileInView
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.timeAtEnd
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace

/** How often the page is asked for while it is in view. */
private const val TOGETHER_REFRESH_MILLIS = 60_000L

/** The page. @param modifier size and padding from the frame. */
@Composable
fun TogetherScreen(modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val language = interfaceLanguage()
    val loader = viewModel(key = "together-$language") { TogetherViewModel(backend, language) }.loader
    val state by loader.state.collectAsStateWithLifecycle()
    val isRefreshing by loader.isRefreshing.collectAsStateWithLifecycle()
    val title = stringResource(Res.string.common__nav__together)
    RepeatWhileInView(loader, TOGETHER_REFRESH_MILLIS, loader::refreshQuietly)
    ListPage(
        modifier,
        bar = { ScreenTopBar(title) { SearchForumsButton { navigator.open(AppRoute.ForumSearch()) } } },
        pull = PullToRefresh(isRefreshing, loader::refresh),
    ) {
        ListPageState(state, title, loader::tryAgain, { RowsSkeleton() }) { TogetherList(it, navigator) }
    }
}

/** The search icon of Together. */
@Composable
private fun SearchForumsButton(onClick: () -> Unit) =
    IconButton(GhemotocIcons.Search, stringResource(Res.string.forums__search__title), onClick)

/** What is new, then the forums, then the spaces. */
@Composable
private fun TogetherList(content: TogetherContent, navigator: AppNavigator) = PageList {
    if (content.newForYou.isNotEmpty()) {
        section(key = "new-heading") { SectionTitle(stringResource(Res.string.forums__newForYou__heading)) }
        pageRows(content.newForYou, key = { "new-${it.number}" }) { thread ->
            NewThreadRow(thread) { navigator.open(AppRoute.Thread(thread.number)) }
        }
    }
    section(key = "forums-heading") { SectionTitle(stringResource(Res.string.common__nav__menu__forums)) }
    pageRows(content.forums, key = { "forum-${it.slug}" }) { forum ->
        ForumLine(forum) { navigator.open(AppRoute.Forum(forum.slug)) }
    }
    section(key = "spaces-heading") { SectionTitle(stringResource(Res.string.spaces__title)) }
    pageRows(content.joined, key = { "space-${it.slug}" }) { space ->
        // The rows after the spaces belong to the same list, so the last space has its line too.
        CompositionLocalProvider(LocalHasLineUnder provides true) {
            SettingRow(space.name, { navigator.open(AppRoute.Space(space.slug)) })
        }
    }
    item(key = "spaces-ways") { SpaceWays(navigator) }
}

/** Find a space, and Join a class, which happens on the website until classes are in the app. */
@Composable
private fun SpaceWays(navigator: AppNavigator) {
    val openSite = openSitePage()
    PageSection(top = GhemotocSpace.none) {
        Column {
            SettingRow(stringResource(Res.string.appForums__findSpace), { navigator.open(AppRoute.Spaces) })
            LastRow { SettingRow(stringResource(Res.string.spaces__joinClassLink), { openSite("/class") }) }
        }
    }
}

/** A heading with the usual room above it. */
private fun LazyListScope.section(key: String, content: @Composable () -> Unit) =
    item(key = key) { PageSection(top = GhemotocSpace.section) { content() } }

/** A thread with new posts; it opens at the first of them. */
@Composable
private fun NewThreadRow(thread: NewThreadAnswer, onOpen: () -> Unit) {
    val count = pluralStringResource(Res.plurals.forums__newForYou__count, thread.newCount, thread.newCount)
    ListRow(thread.title, metaLine(thread.forumName, count), titleLook(), onOpen, end = timeAtEnd(thread.lastPostAt))
}

/** One forum, with "New" at its end while it has threads the member hasn't read. */
@Composable
internal fun ForumLine(forum: ForumRow, onOpen: () -> Unit) {
    val new = if (forum.hasNew) stringResource(Res.string.messages__list__new) else null
    SettingRow(forum.name, onOpen, value = new)
}
