/*
 * Together: what is new in the followed threads, the forums, the member's spaces and the other threads
 * they follow (S1-E16-24, S1-E16-39 and S1-E16-89; boards F01 and F01b).
 * Who calls it: RouteScreen, for the route Together, which Home's row opens.
 * What it calls next: a thread at its first new post, a forum, a space, and the searches.
 */
package tech.ghemotoc.ui.forums

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.HeadingWithLink
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.LocalHasLineUnder
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PullToRefresh
import tech.ghemotoc.ui.components.RowTo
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
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appForums__findSpace
import tech.ghemotoc.ui.resources.appForums__followedThreads
import tech.ghemotoc.ui.resources.common__nav__menu__forums
import tech.ghemotoc.ui.resources.common__nav__together
import tech.ghemotoc.ui.resources.forums__list__replies
import tech.ghemotoc.ui.resources.forums__newForYou__count
import tech.ghemotoc.ui.resources.forums__newForYou__heading
import tech.ghemotoc.ui.resources.forums__search__title
import tech.ghemotoc.ui.resources.recipes__contents__showMore
import tech.ghemotoc.ui.resources.spaces__joinClassLink
import tech.ghemotoc.ui.resources.spaces__title
import tech.ghemotoc.ui.state.RepeatWhileInView
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.timeAtEnd
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace

/** How often the page is asked for while it is in view. */
private const val TOGETHER_REFRESH_MILLIS = 60_000L

/** How many followed threads stand under a heading before "Show more". */
private const val THREADS_AT_FIRST = 5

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

/**
 * What is new first, then the forums and the spaces. The followed threads without news stand last:
 * with nothing new, the page opens on its forums (S1-E16-89).
 */
@Composable
private fun TogetherList(content: TogetherContent, navigator: AppNavigator) {
    var isNewUnfolded by rememberSaveable { mutableStateOf(false) }
    var isReadUnfolded by rememberSaveable { mutableStateOf(false) }
    val open = { thread: FollowedThreadAnswer -> navigator.open(AppRoute.Thread(thread.number)) }
    PageList {
        newThreads(content.news, isNewUnfolded, { isNewUnfolded = true }) { navigator.open(AppRoute.Thread(it.number)) }
        forumsAndSpaces(content, navigator)
        followedThreads(
            Res.string.appForums__followedThreads,
            content.followedWithoutNews,
            isReadUnfolded,
            { isReadUnfolded = true },
            open,
        )
    }
}

/** "New since the last visit": each thread with its forum and "3 new"; it opens at the first new post. */
private fun LazyListScope.newThreads(
    threads: List<NewThreadAnswer>,
    isUnfolded: Boolean,
    onUnfold: () -> Unit,
    onOpen: (NewThreadAnswer) -> Unit,
) {
    if (threads.isEmpty()) return
    val shown = if (isUnfolded) threads else threads.take(THREADS_AT_FIRST)
    val hidden = threads.size - shown.size
    section(key = "heading-new") { SectionTitle(stringResource(Res.string.forums__newForYou__heading)) }
    pageRows(shown, key = { "new-${it.number}" }) { thread -> NewThreadRow(thread) { onOpen(thread) } }
    if (hidden > 0) item(key = "more-new") {
        PageSection(top = GhemotocSpace.none) {
            LinkButton(pluralStringResource(Res.plurals.recipes__contents__showMore, hidden, hidden), onUnfold)
        }
    }
}

/** Some followed threads under their [heading], the latest post first; the rest come with "Show 12 more". */
private fun LazyListScope.followedThreads(
    heading: StringResource,
    threads: List<FollowedThreadAnswer>,
    isUnfolded: Boolean,
    onUnfold: () -> Unit,
    onOpen: (FollowedThreadAnswer) -> Unit,
) {
    if (threads.isEmpty()) return
    val shown = if (isUnfolded) threads else threads.take(THREADS_AT_FIRST)
    val hidden = threads.size - shown.size
    section(key = "heading-${heading.key}") { SectionTitle(stringResource(heading)) }
    pageRows(shown, key = { "followed-${it.number}" }) { thread -> FollowedThreadRow(thread) { onOpen(thread) } }
    if (hidden > 0) item(key = "more-${heading.key}") {
        PageSection(top = GhemotocSpace.none) {
            LinkButton(pluralStringResource(Res.plurals.recipes__contents__showMore, hidden, hidden), onUnfold)
        }
    }
}

/** Every forum, then the member's spaces and the ways into another one. */
private fun LazyListScope.forumsAndSpaces(content: TogetherContent, navigator: AppNavigator) {
    section(key = "forums-heading") { SectionTitle(stringResource(Res.string.common__nav__menu__forums)) }
    pageRows(content.forums, key = { "forum-${it.slug}" }) { forum ->
        ForumLine(forum, isBesideTiles = true) { navigator.open(AppRoute.Forum(forum.slug)) }
    }
    val hasSpaces = content.joined.isNotEmpty()
    section(key = "spaces-heading") { SpacesHeading(hasSpaces) { navigator.open(AppRoute.Spaces) } }
    pageRows(content.joined, key = { "space-${it.slug}" }) { space ->
        // The rows after the spaces belong to the same list, so the last space has its line too.
        CompositionLocalProvider(LocalHasLineUnder provides true) {
            val count = content.newCounts[space.forumSlug] ?: 0
            val open = { navigator.open(AppRoute.Space(space.slug)) }
            SettingRow(space.name, open, value = newCountWords(count), tile = spaceTile(space))
        }
    }
    item(key = "spaces-ways") { SpaceWays(hasSpaces, navigator) }
}

/** "Spaces", with "Find a space" at its end once the member is in one (board F01). */
@Composable
private fun SpacesHeading(hasSpaces: Boolean, onFind: () -> Unit) {
    val title = stringResource(Res.string.spaces__title)
    if (hasSpaces) HeadingWithLink(title, stringResource(Res.string.appForums__findSpace), onOpen = onFind) else SectionTitle(title)
}

/** Join a class with a teacher's code; and Find a space while the heading doesn't have it (board F01b). */
@Composable
private fun SpaceWays(hasSpaces: Boolean, navigator: AppNavigator) {
    PageSection(top = GhemotocSpace.none) {
        Column {
            if (!hasSpaces) SettingRow(stringResource(Res.string.appForums__findSpace), { navigator.open(AppRoute.Spaces) })
            LastRow { SettingRow(stringResource(Res.string.spaces__joinClassLink), { navigator.open(AppRoute.JoinClass()) }) }
        }
    }
}

/** A heading with the usual room above it. */
private fun LazyListScope.section(key: String, content: @Composable () -> Unit) =
    item(key = key) { PageSection(top = GhemotocSpace.section) { content() } }

/** A followed thread and how many replies came, without "New", which the heading says; it opens at the first of them. */
@Composable
private fun FollowedThreadRow(thread: FollowedThreadAnswer, onOpen: () -> Unit) {
    val count = thread.newCount
    val replies = if (count > 0) pluralStringResource(Res.plurals.forums__list__replies, count, count) else null
    RowTo(AppRoute.Thread(thread.number)) {
        ListRow(thread.title, replies, titleLook(), onOpen, end = timeAtEnd(thread.lastPostAt))
    }
}

/** One thread with news: its title, then its forum and how many posts are new. */
@Composable
private fun NewThreadRow(thread: NewThreadAnswer, onOpen: () -> Unit) {
    val count = pluralStringResource(Res.plurals.forums__newForYou__count, thread.newCount, thread.newCount)
    RowTo(AppRoute.Thread(thread.number)) {
        ListRow(thread.title, metaLine(thread.forumName, count), titleLook(), onOpen, end = timeAtEnd(thread.lastPostAt.orEmpty()))
    }
}

/**
 * One forum, with its icon in front and "3 new" at its end while it has threads the member hasn't
 * read. A subforum has no icon (S1-E20-28).
 *
 * @param isBesideTiles true in a list that also has forums with an icon, so a subforum leaves the
 *   icon's room empty and its name stands under theirs.
 */
@Composable
internal fun ForumLine(forum: ForumRow, isBesideTiles: Boolean, onOpen: () -> Unit) {
    val tile = when {
        forum.level == FORUM_LEVEL -> forumTile(forum.icon)
        isBesideTiles -> emptyTile()
        else -> null
    }
    SettingRow(forum.name, onOpen, value = newCountWords(forum.newCount), tile = tile)
}
