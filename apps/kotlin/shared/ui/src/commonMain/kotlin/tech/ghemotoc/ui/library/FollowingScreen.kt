/*
 * What the member follows: writers, stories, genres and tags (APPS-LIB-1; opened from board X17,
 * with the website's words).
 * Who calls it: RouteScreen, for the route Following.
 * What it calls next: FollowingViewModel, the writer page and the story page.
 *
 * Genres and tags are lines without a tap until Search has pages for them.
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.SectionHeading
import tech.ghemotoc.ui.covers.coverWriterName
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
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
import tech.ghemotoc.ui.signin.PageHeading
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.stories.ForwardArrow
import tech.ghemotoc.ui.stories.StoryRow
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.timeAgo
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The page. @param modifier size and padding from the frame. */
@Composable
fun FollowingScreen(modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val loader = viewModel(key = "following") { FollowingViewModel(backend) }.loader
    val state by loader.state.collectAsStateWithLifecycle()
    RefreshOnReturn(loader)
    PushedPage(modifier) {
        val title = stringResource(Res.string.library__following__heading)
        LibraryPage(state, title, loader::tryAgain, { RowsSkeleton() }) { follows ->
            LazyColumn {
                item(key = "title") { Box(Modifier.padding(top = 24.dp)) { PageHeading(title) } }
                followedGroups(follows, navigator::open)
            }
        }
    }
}

/** A heading and rows for each kind that has something in it. */
private fun LazyListScope.followedGroups(follows: FollowsAnswer, open: (AppRoute) -> Unit) {
    if (follows.total == 0) {
        item(key = "empty") {
            Box(Modifier.padding(top = 16.dp)) { PageText(stringResource(Res.string.library__following__empty)) }
        }
    }
    group(Res.string.library__following__writers, follows.writers.size)
    items(follows.writers, key = { "writer-${it.handle}" }) { writer ->
        WriterRow(writer, onOpen = { open(AppRoute.Writer(writer.handle)) })
    }
    group(Res.string.library__following__stories, follows.stories.size)
    items(follows.stories, key = { "story-${it.id}" }) { story ->
        val meta = metaLine(story.writer.shownName, lastUpdate(story.lastChapterPublishedAt))
        StoryRow(story, meta, onOpen = { open(AppRoute.Story(story.slug)) })
    }
    group(Res.string.library__following__topics, follows.genres.size + follows.tags.size)
    items(follows.genres, key = { "genre-$it" }) { slug -> TopicRow(genreName(slug)) }
    items(follows.tags, key = { "tag-$it" }) { name -> TopicRow("#$name") }
}

/** "Writers · 3", left out while there are none. */
private fun LazyListScope.group(heading: StringResource, count: Int) {
    if (count == 0) return
    item(key = "heading-${heading.key}") {
        SectionHeading(stringResource(heading, count), Modifier.padding(top = 24.dp))
    }
}

/** A writer and when they last published; the whole row is one button. */
@Composable
private fun WriterRow(writer: FollowedWriterAnswer, onOpen: () -> Unit) {
    val colors = GhemotocTokens.colors
    Column(Modifier.fillMaxWidth().clickable(role = Role.Button, onClick = onOpen)) {
        Row(
            Modifier.fillMaxWidth().heightIn(min = 72.dp).padding(vertical = 12.dp),
            horizontalArrangement = Arrangement.spacedBy(16.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Column(Modifier.weight(1f)) {
                Text(
                    coverWriterName(writer.handle, writer.displayName),
                    style = MaterialTheme.typography.titleMedium,
                    color = colors.heading,
                )
                MetaText(lastUpdate(writer.lastPublishedAt))
            }
            ForwardArrow()
        }
        HorizontalDivider(color = colors.border)
    }
}

/** "last update 2 days ago", or "nothing published yet". */
@Composable
private fun lastUpdate(publishedAt: String?): String {
    val ago = timeAgo(publishedAt) ?: return stringResource(Res.string.library__following__nothingYet)
    return stringResource(Res.string.library__following__lastUpdate, ago)
}

/** A genre or a tag. */
@Composable
private fun TopicRow(name: String) {
    Column {
        Text(
            name,
            Modifier.fillMaxWidth().padding(vertical = 16.dp),
            style = MaterialTheme.typography.labelLarge,
            color = GhemotocTokens.colors.heading,
        )
        HorizontalDivider(color = GhemotocTokens.colors.border)
    }
}

/** The four genres a member can follow; a new one shows its address word until the app knows it. */
@Composable
private fun genreName(slug: String): String = when (slug) {
    "fiction" -> stringResource(Res.string.writing__categories__fiction)
    "poetry" -> stringResource(Res.string.writing__categories__poetry)
    "nonfiction_essays" -> stringResource(Res.string.writing__categories__nonfiction_essays)
    "plays" -> stringResource(Res.string.writing__categories__plays)
    else -> slug
}
