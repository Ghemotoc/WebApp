/*
 * What the member follows: writers, stories, genres and tags (APPS-LIB-1; opened from board X17,
 * with the website's words).
 * Who calls it: RouteScreen, for the route Following.
 * What it calls next: FollowingViewModel, the writer page and the story page.
 *
 * Genres and tags are lines without a tap until Search has pages for them.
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
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.StartMessage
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
import tech.ghemotoc.ui.resources.writing__categories__fiction
import tech.ghemotoc.ui.resources.writing__categories__nonfiction_essays
import tech.ghemotoc.ui.resources.writing__categories__plays
import tech.ghemotoc.ui.resources.writing__categories__poetry
import tech.ghemotoc.ui.stories.StoryRow
import tech.ghemotoc.ui.stories.timeAtEnd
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
            PageList { followedGroups(follows, navigator::open) }
        }
    }
}

/** A heading and rows for each kind that has something in it. */
private fun LazyListScope.followedGroups(follows: FollowsAnswer, open: (AppRoute) -> Unit) {
    if (follows.total == 0) {
        item(key = "empty") {
            PageSection(top = GhemotocSpace.section) { StartMessage(stringResource(Res.string.library__following__empty)) }
        }
    }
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
    pageRows(follows.genres + follows.tags.map { "#$it" }, key = { "topic-$it" }) { topic -> TopicRow(topicName(topic)) }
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

/** A genre or a tag; it opens nothing yet. */
@Composable
private fun TopicRow(name: String) = ListRow(name, line = null, titleLook(GhemotocText.body), onOpen = null)

/** The four genres a member can follow; a tag, or a genre the app doesn't know yet, shows as it is. */
@Composable
private fun topicName(topic: String): String = when (topic) {
    "fiction" -> stringResource(Res.string.writing__categories__fiction)
    "poetry" -> stringResource(Res.string.writing__categories__poetry)
    "nonfiction_essays" -> stringResource(Res.string.writing__categories__nonfiction_essays)
    "plays" -> stringResource(Res.string.writing__categories__plays)
    else -> topic
}
