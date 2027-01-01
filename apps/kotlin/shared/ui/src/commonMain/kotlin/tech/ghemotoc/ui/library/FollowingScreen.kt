/*
 * What the member follows: writers, stories, genres and tags (APPS-LIB-1; opened from board X17,
 * with the website's words).
 * Who calls it: RouteScreen, for the route Following.
 * What it calls next: FollowingViewModel; the writer, the story and the list of a genre or a tag.
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.ForwardArrow
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.covers.coverWriterName
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.people.PersonRow
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.library__following__empty
import tech.ghemotoc.ui.resources.library__following__heading
import tech.ghemotoc.ui.resources.library__following__lastUpdate
import tech.ghemotoc.ui.resources.library__following__nothingYet
import tech.ghemotoc.ui.resources.library__following__stories
import tech.ghemotoc.ui.resources.library__following__topics
import tech.ghemotoc.ui.resources.library__following__writers
import tech.ghemotoc.ui.resources.library__start__findStory
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.StoryRow
import tech.ghemotoc.ui.stories.listTitle
import tech.ghemotoc.ui.stories.timeAtEnd
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText

/** The page. @param modifier size and padding from the frame. */
@Composable
fun FollowingScreen(modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val loader = viewModel(key = "following") { FollowingViewModel(backend) }.loader
    val state by loader.state.collectAsStateWithLifecycle()
    RefreshOnReturn(loader)
    val title = stringResource(Res.string.library__following__heading)
    ListPage(modifier, bar = { ScreenTopBar(title) }) {
        ListPageState(state, title, loader::tryAgain, { RowsSkeleton() }, { LibrarySignedOut() }) { follows ->
            if (follows.total == 0) {
                StartPage { NothingFollowed(onFind = { navigator.open(AppRoute.Browse) }) }
            } else {
                PageList { followedGroups(follows, navigator::open) }
            }
        }
    }
}

/** Nobody and nothing followed yet (board X54b). */
@Composable
private fun NothingFollowed(onFind: () -> Unit) {
    StartMessage(stringResource(Res.string.library__following__empty), tile = GhemotocIcons.Library) {
        ButtonGroup { MainButton(stringResource(Res.string.library__start__findStory), onFind) }
    }
}

/** A heading and rows for each kind that has something in it. */
private fun LazyListScope.followedGroups(follows: FollowsAnswer, open: (AppRoute) -> Unit) {
    group(Res.string.library__following__writers, follows.writers.size)
    pageRows(follows.writers, key = { "writer-${it.handle}" }) { writer ->
        WriterRow(writer, onOpen = { open(AppRoute.Writer(writer.handle)) })
    }
    group(Res.string.library__following__stories, follows.stories.size)
    pageRows(follows.stories, key = { "story-${it.id}" }) { story ->
        StoryRow(
            story,
            meta = story.writer.shownName,
            onOpen = { open(AppRoute.Story(story.slug)) },
            end = lastUpdate(story.lastChapterPublishedAt),
        )
    }
    group(Res.string.library__following__topics, follows.genres.size + follows.tags.size)
    // One list, so that the line between the last genre and the first tag stays.
    val topics = follows.genres.map { AppRoute.StoryList(StoryListKind.Category, it) } +
        follows.tags.map { AppRoute.StoryList(StoryListKind.Tag, it) }
    pageRows(topics, key = { "topic-${it.kind.key}-${it.listKey}" }) { topic -> TopicRow(topic, onOpen = { open(topic) }) }
}

/** "Writers · 3", left out while there are none. */
private fun LazyListScope.group(heading: StringResource, count: Int) {
    if (count == 0) return
    item(key = "heading-${heading.key}") {
        PageSection(top = GhemotocSpace.section) { SectionTitle(stringResource(heading, count)) }
    }
}

/** A writer and when they last published; the whole row is one button. */
@Composable
private fun WriterRow(writer: FollowedWriterAnswer, onOpen: () -> Unit) {
    val end = lastUpdate(writer.lastPublishedAt)
    PersonRow(
        name = coverWriterName(writer.handle, writer.displayName),
        handle = writer.handle,
        line = if (end == null) stringResource(Res.string.library__following__nothingYet) else null,
        onOpen = onOpen,
        end = end,
    )
}

/** "2 d", read as "last update 2 days ago"; null before anything is out. */
@Composable
private fun lastUpdate(publishedAt: String?): RowEnd? =
    timeAtEnd(publishedAt) { ago -> stringResource(Res.string.library__following__lastUpdate, ago) }

/** A genre or a tag; it opens the list of its stories. */
@Composable
private fun TopicRow(topic: AppRoute.StoryList, onOpen: () -> Unit) =
    ListRow(listTitle(topic.kind, topic.listKey), line = null, titleLook(GhemotocText.body), onOpen = onOpen, after = { ForwardArrow() })
