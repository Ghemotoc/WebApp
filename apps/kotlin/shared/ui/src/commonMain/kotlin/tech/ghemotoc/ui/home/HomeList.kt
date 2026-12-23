/*
 * Home's scrolling page: the title, then the sections of the state on screen (APPS-HUB-1).
 * Who calls it: HomePage.
 * What it calls next: the card, rows and shelves in ui/home and ui/stories, and the shared
 * Loading and Could not load states in ui/state.
 */
package tech.ghemotoc.ui.home

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.BarButton
import tech.ghemotoc.ui.components.PageFoot
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PageTitle
import tech.ghemotoc.ui.components.SectionHeading
import tech.ghemotoc.ui.components.TwoColumnPage
import tech.ghemotoc.ui.inbox.InboxButton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appHome__fromFollowed
import tech.ghemotoc.ui.resources.appHome__joinLine
import tech.ghemotoc.ui.resources.appHome__newChapters
import tech.ghemotoc.ui.resources.common__website__completed
import tech.ghemotoc.ui.resources.common__website__noTrendingYet
import tech.ghemotoc.ui.resources.common__website__trending
import tech.ghemotoc.ui.resources.search__page__heading
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.StoryRow
import tech.ghemotoc.ui.stories.StoryShelf
import tech.ghemotoc.ui.stories.StoryShelfContent
import tech.ghemotoc.ui.stories.ViewMore
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.partCount
import tech.ghemotoc.ui.stories.timeAgo
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The page for [state], always under its [title], so the title never jumps while content loads. */
@Composable
internal fun HomeList(state: ScreenState<HomeContent>, title: String, inboxCount: Int?, actions: HomeActions) {
    val member = (state as? ScreenState.Ready)?.value as? HomeContent.Member
    if (member?.continueReading != null && member.newChapters.isNotEmpty()) {
        return MemberHome(member, member.continueReading, title, inboxCount, actions)
    }
    val failedTries = rememberFailedTries(state)
    LazyColumn(Modifier.fillMaxSize()) {
        item(key = "title") { HomeTitle(title, inboxCount, actions) }
        when (state) {
            ScreenState.Loading -> item(key = "loading") {
                PageSection { LoadingPlaceholder(pageName = title) { HomeSkeleton() } }
            }
            is ScreenState.Problem -> item(key = "problem") {
                PageSection { CouldNotLoad(state.problem, failedTries, onTryAgain = actions.tryAgain) }
            }
            // Home always has something to say, so the loader never sends Empty.
            ScreenState.Empty -> item(key = "nothing") { NothingTrending() }
            is ScreenState.Ready -> when (val content = state.value) {
                is HomeContent.Member -> memberSections(content, actions)
                is HomeContent.Visitor -> visitorSections(content, actions)
            }
        }
        item(key = "foot") { PageFoot() }
    }
}

/** The title, with Search on Android and, for a member, the Inbox above it (boards A01 and K09). */
@Composable
private fun HomeTitle(title: String, inboxCount: Int?, actions: HomeActions) {
    val openSearch = actions.openSearch
    if (openSearch == null && inboxCount == null) return PageTitle(title)
    PageTitle(title) {
        if (openSearch != null) {
            BarButton(GhemotocIcons.Search, stringResource(Res.string.search__page__heading), onClick = openSearch)
        }
        if (inboxCount != null) InboxButton(inboxCount, actions.openInbox)
    }
}

/** The card and the new chapters: one under the other, or side by side on a wide window. */
@Composable
private fun MemberHome(
    content: HomeContent.Member,
    reading: ContinueReadingAnswer,
    title: String,
    inboxCount: Int?,
    actions: HomeActions,
) = TwoColumnPage(
    head = {
        item(key = "title") { HomeTitle(title, inboxCount, actions) }
        item(key = "continue") { PageSection { ContinueReadingCard(reading, actions.openChapter) } }
    },
    rest = { newChapters(content.newChapters, actions) },
)

/** A member's sections when one half is missing: the card or new chapters or, with none, trending stories. */
private fun LazyListScope.memberSections(content: HomeContent.Member, actions: HomeActions) {
    if (content.continueReading != null) {
        item(key = "continue") {
            PageSection { ContinueReadingCard(content.continueReading, actions.openChapter) }
        }
    }
    if (content.newChapters.isEmpty()) {
        content.trending?.let { trendingSection(it, actions) }
    } else {
        newChapters(content.newChapters, actions)
    }
}

/** The newest chapters of followed writers and stories. */
private fun LazyListScope.newChapters(stories: List<StoryCardAnswer>, actions: HomeActions) {
    item(key = "new-heading") { NewChaptersHeading() }
    items(stories, key = { it.id }) { story ->
        PageSection(top = GhemotocSpace.none) {
            StoryRow(story, meta = newChapterLine(story), onOpen = { actions.openStory(story.slug) })
        }
    }
}

/** A visitor's sections: trending, completed, and what joining adds. */
private fun LazyListScope.visitorSections(content: HomeContent.Visitor, actions: HomeActions) {
    trendingSection(content.trending, actions)
    if (content.completed.stories.isNotEmpty()) {
        item(key = "completed") {
            Shelf(stringResource(Res.string.common__website__completed), content.completed, actions)
        }
    }
    item(key = "join") {
        PageSection(top = GhemotocSpace.huge) {
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
                Text(
                    stringResource(Res.string.appHome__joinLine),
                    style = GhemotocText.body,
                    color = GhemotocTokens.colors.body,
                )
                JoinOrLogIn()
            }
        }
    }
}

/** The Trending shelf, or one line saying there is nothing yet. */
private fun LazyListScope.trendingSection(trending: StoryShelfContent, actions: HomeActions) {
    item(key = "trending") {
        if (trending.stories.isEmpty()) {
            NothingTrending()
        } else {
            Shelf(stringResource(Res.string.common__website__trending), trending, actions)
        }
    }
}

/** A heading and its shelf; the covers scroll to the screen's edge. */
@Composable
private fun Shelf(title: String, content: StoryShelfContent, actions: HomeActions) {
    val viewMore = ViewMore(title, content.total) { actions.openList(content.request) }
    Column(
        Modifier
            .fillMaxWidth()
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
            .padding(top = GhemotocSpace.section),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
    ) {
        SectionHeading(title, Modifier.padding(horizontal = GhemotocSpace.pageMargin))
        StoryShelf(
            content.stories,
            edge = GhemotocSpace.pageMargin,
            onOpen = { actions.openStory(it.slug) },
            viewMore = viewMore.takeIf { content.hasMore },
        )
    }
}

/** "New chapters", and whose they are. */
@Composable
private fun NewChaptersHeading() {
    PageSection(top = GhemotocSpace.section) {
        Column {
            SectionHeading(stringResource(Res.string.appHome__newChapters))
            Text(
                stringResource(Res.string.appHome__fromFollowed),
                style = GhemotocText.meta,
                color = GhemotocTokens.colors.meta,
            )
        }
    }
}

/** The Trending section on a quiet week. */
@Composable
private fun NothingTrending() {
    PageSection(top = GhemotocSpace.section) {
        Text(
            stringResource(Res.string.common__website__noTrendingYet),
            style = GhemotocText.body,
            color = GhemotocTokens.colors.body,
        )
    }
}

/** "inkwolf · 15 chapters · 2 hours ago". */
@Composable
private fun newChapterLine(story: StoryCardAnswer): String =
    metaLine(story.writer.shownName, partCount(story), timeAgo(story.lastChapterPublishedAt))

/** Grey blocks in the shape of the card and three rows (board X39). */
@Composable
internal fun ColumnScope.HomeSkeleton() {
    SkeletonBlock(Modifier.fillMaxWidth().height(GhemotocSize.placeholderCard), RoundedCornerShape(GhemotocRadii.card))
    Row(Modifier.fillMaxWidth().padding(top = GhemotocSpace.section), horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
        repeat(3) {
            SkeletonBlock(Modifier.weight(1f).aspectRatio(2f / 3f), RoundedCornerShape(GhemotocRadii.cover))
        }
    }
    SkeletonBlock(Modifier.fillMaxWidth(0.6f).padding(top = GhemotocSpace.large).height(GhemotocSize.placeholderLine))
}
