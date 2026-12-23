/*
 * Home's scrolling page: the title, then the sections of the state on screen (APPS-HUB-1).
 * Who calls it: HomePage.
 * What it calls next: the card, rows and shelves in ui/home and ui/stories, and the shared
 * Loading and Could not load states in ui/state.
 */
package tech.ghemotoc.ui.home

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.PageTitle
import tech.ghemotoc.ui.components.SectionHeading
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appHome__fromFollowed
import tech.ghemotoc.ui.resources.appHome__joinLine
import tech.ghemotoc.ui.resources.appHome__newChapters
import tech.ghemotoc.ui.resources.common__website__completed
import tech.ghemotoc.ui.resources.common__website__noTrendingYet
import tech.ghemotoc.ui.resources.common__website__trending
import tech.ghemotoc.ui.resources.discovery__card__chapters
import tech.ghemotoc.ui.resources.reading__storyPage__poemCountFact
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.StoryRow
import tech.ghemotoc.ui.stories.StoryShelf
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.timeAgo
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The page's side margin on a phone. */
private val PageEdge = 16.dp

/** Lines stay readable on a phone held sideways and a small tablet. */
private val WidestContent = 720.dp

/** The page for [state], always under its [title], so the title never jumps while content loads. */
@Composable
internal fun HomeList(state: ScreenState<HomeContent>, title: String, actions: HomeActions) {
    val failedTries = rememberFailedTries(state)
    LazyColumn(Modifier.fillMaxSize()) {
        item(key = "title") { PageTitle(title) }
        when (state) {
            ScreenState.Loading -> item(key = "loading") {
                Section { LoadingPlaceholder(pageName = title) { HomeSkeleton() } }
            }
            is ScreenState.Problem -> item(key = "problem") {
                Section { CouldNotLoad(state.problem, failedTries, onTryAgain = actions.tryAgain) }
            }
            // Home always has something to say, so the loader never sends Empty.
            ScreenState.Empty -> item(key = "nothing") { NothingTrending() }
            is ScreenState.Ready -> when (val content = state.value) {
                is HomeContent.Member -> memberSections(content, actions)
                is HomeContent.Visitor -> visitorSections(content, actions)
            }
        }
        // Room to scroll the last line clear of the bars at the foot.
        item(key = "foot") {
            Spacer(
                Modifier
                    .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Bottom))
                    .height(24.dp),
            )
        }
    }
}

/** A member's sections: the card, then new chapters or, with none, trending stories. */
private fun LazyListScope.memberSections(content: HomeContent.Member, actions: HomeActions) {
    if (content.continueReading != null) {
        item(key = "continue") {
            Section { ContinueReadingCard(content.continueReading, actions.openChapter) }
        }
    }
    if (content.newChapters.isEmpty()) {
        trendingSection(content.trending, actions)
        return
    }
    item(key = "new-heading") { NewChaptersHeading() }
    items(content.newChapters, key = { it.id }) { story ->
        Section(top = 0) {
            StoryRow(story, meta = newChapterLine(story), onOpen = { actions.openStory(story.slug) })
        }
    }
}

/** A visitor's sections: trending, completed, and what joining adds. */
private fun LazyListScope.visitorSections(content: HomeContent.Visitor, actions: HomeActions) {
    trendingSection(content.trending, actions)
    if (content.completed.isNotEmpty()) {
        item(key = "completed") {
            Shelf(stringResource(Res.string.common__website__completed), content.completed, actions)
        }
    }
    item(key = "join") {
        Section(top = 32) {
            Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
                Text(
                    stringResource(Res.string.appHome__joinLine),
                    style = MaterialTheme.typography.bodyMedium,
                    color = GhemotocTokens.colors.body,
                )
                JoinOrLogIn()
            }
        }
    }
}

/** The Trending shelf, or one line saying there is nothing yet. */
private fun LazyListScope.trendingSection(stories: List<StoryCardAnswer>, actions: HomeActions) {
    item(key = "trending") {
        if (stories.isEmpty()) {
            NothingTrending()
        } else {
            Shelf(stringResource(Res.string.common__website__trending), stories, actions)
        }
    }
}

/** A part of the page: inside the margins, clear of a camera at the side, never too wide. */
@Composable
private fun Section(top: Int = 16, content: @Composable () -> Unit) {
    Box(
        Modifier
            .fillMaxWidth()
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
            .padding(start = PageEdge, end = PageEdge, top = top.dp),
        contentAlignment = Alignment.TopCenter,
    ) {
        Box(Modifier.widthIn(max = WidestContent).fillMaxWidth()) { content() }
    }
}

/** A heading and its shelf; the covers scroll to the screen's edge. */
@Composable
private fun Shelf(title: String, stories: List<StoryCardAnswer>, actions: HomeActions) {
    Column(
        Modifier
            .fillMaxWidth()
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
            .padding(top = 24.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        SectionHeading(title, Modifier.padding(horizontal = PageEdge))
        StoryShelf(stories, edge = PageEdge, onOpen = { actions.openStory(it.slug) })
    }
}

/** "New chapters", and whose they are. */
@Composable
private fun NewChaptersHeading() {
    Section(top = 24) {
        Column {
            SectionHeading(stringResource(Res.string.appHome__newChapters))
            Text(
                stringResource(Res.string.appHome__fromFollowed),
                style = MaterialTheme.typography.bodySmall,
                color = GhemotocTokens.colors.meta,
            )
        }
    }
}

/** The Trending section on a quiet week. */
@Composable
private fun NothingTrending() {
    Section(top = 24) {
        Text(
            stringResource(Res.string.common__website__noTrendingYet),
            style = MaterialTheme.typography.bodyMedium,
            color = GhemotocTokens.colors.body,
        )
    }
}

/** "inkwolf · 15 chapters · 2 hours ago". */
@Composable
private fun newChapterLine(story: StoryCardAnswer): String {
    val countText =
        if (story.isPoetry) Res.plurals.reading__storyPage__poemCountFact else Res.plurals.discovery__card__chapters
    val count = pluralStringResource(countText, story.chapterCount, story.chapterCount)
    return metaLine(story.writer.shownName, count, timeAgo(story.lastChapterPublishedAt))
}

/** Grey blocks in the shape of the card and three rows (board X39). */
@Composable
internal fun ColumnScope.HomeSkeleton() {
    SkeletonBlock(Modifier.fillMaxWidth().height(200.dp), RoundedCornerShape(GhemotocRadii.card))
    Row(Modifier.fillMaxWidth().padding(top = 24.dp), horizontalArrangement = Arrangement.spacedBy(16.dp)) {
        repeat(3) {
            SkeletonBlock(Modifier.weight(1f).aspectRatio(2f / 3f), RoundedCornerShape(GhemotocRadii.cover))
        }
    }
    SkeletonBlock(Modifier.fillMaxWidth(0.6f).padding(top = 16.dp).height(16.dp))
}
