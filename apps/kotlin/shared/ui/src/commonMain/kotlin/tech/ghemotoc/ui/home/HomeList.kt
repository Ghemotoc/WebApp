/*
 * Home's content under its bar, for the state on screen (APPS-HUB-1; template and boards A01, A16
 * and X06 of S1-E16-18a).
 * Who calls it: HomePage.
 * What it calls next: the cards, rows and shelves in ui/home and ui/stories, inside the shared page
 * parts of ui/components/ListPage.
 */
package tech.ghemotoc.ui.home

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.LocalPageBeside
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PageTitle
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.continuing.ContinueBox
import tech.ghemotoc.ui.inbox.InboxButton
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.LocalSideMenu
import tech.ghemotoc.ui.navigation.SideMenu
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appHome__newChapters
import tech.ghemotoc.ui.resources.common__website__completed
import tech.ghemotoc.ui.resources.common__website__noTrendingYet
import tech.ghemotoc.ui.resources.common__website__trending
import tech.ghemotoc.ui.resources.search__page__heading
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.stories.ShelfSection
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.StoryRow
import tech.ghemotoc.ui.stories.StoryShelfContent
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.partCount
import tech.ghemotoc.ui.stories.timeAtEnd
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace

/** How many rows stand in for the new chapters while they load: about a phone's height. */
private const val WAITING_ROWS = 6

/** The bar: the title, with Search on Android and, for a member, the Inbox (boards A01 and K09). */
@Composable
internal fun HomeBar(title: String, inboxCount: Int?, actions: HomeActions) {
    // A side menu has Search and the Inbox itself.
    if (LocalSideMenu.current.hasEveryPage) return PageTitle(title)
    val openSearch = actions.openSearch
    if (openSearch == null && inboxCount == null) return PageTitle(title)
    PageTitle(title) {
        if (openSearch != null) {
            IconButton(GhemotocIcons.Search, stringResource(Res.string.search__page__heading), onClick = openSearch)
        }
        if (inboxCount != null) InboxButton(inboxCount, actions.openInbox)
    }
}

/** The page for [state]. @param title for a screen reader's "Loading Home". */
@Composable
internal fun HomeList(state: ScreenState<HomeContent>, title: String, actions: HomeActions) =
    ListPageState(state, title, actions.tryAgain, loading = { HomeSkeleton() }) { content ->
        when (content) {
            is HomeContent.Member -> MemberHome(content, actions)
            is HomeContent.Visitor -> VisitorHome(content, actions)
        }
    }

/** The cards, then the new chapters, or the shelves for a member who follows nobody yet. */
@Composable
private fun MemberHome(content: HomeContent.Member, actions: HomeActions) {
    val shelves = content.shelves
    val menu = LocalSideMenu.current
    val list = rememberLazyListState()
    // The list holds on to the row in sight, so a card that comes back when the menu closes would
    // stand above the screen. At the top of the page, stay at the top.
    DisposableEffect(menu.hasContinue) {
        val isAtTop = list.firstVisibleItemIndex == 0 && list.firstVisibleItemScrollOffset == 0
        if (isAtTop) list.requestScrollToItem(0)
        onDispose { }
    }
    PageList(list) {
        memberCards(content, menu, actions)
        if (shelves != null) homeShelves(shelves, actions) else newChapters(content.newChapters, actions)
        content.becauseYouRead?.let { row ->
            item(key = "because-you-read") { BecauseYouReadShelf(row, onOpen = { actions.openStory(it.slug) }) }
        }
    }
}

/**
 * What stands before writing, the tips of the first two weeks, the story to go on with, and the way
 * to the forums and spaces.
 *
 * @param menu what the menu beside the page shows already is left out here.
 */
private fun LazyListScope.memberCards(content: HomeContent.Member, menu: SideMenu, actions: HomeActions) {
    content.notice?.let { notice ->
        item(key = "notice") { PageSection { HomeNoticeCard(notice, actions.openStep, actions.termsAccepted) } }
    }
    if (content.hasTips) item(key = "tips") { PageSection { HomeTipsCard(actions.tips) } }
    content.continueReading?.takeUnless { menu.hasContinue }?.let { reading ->
        item(key = "continue") {
            PageSection {
                // The page beside the list has the one main button, so here the menu's box stands.
                if (LocalPageBeside.current == null) {
                    ContinueReadingCard(reading, actions.continueChapter)
                } else {
                    ContinueBox(reading, LocalAppNavigator.current)
                }
            }
        }
    }
    if (!menu.hasEveryPage) item(key = "together") {
        // It belongs to the box above it, so it stands closer.
        val hasBoxAbove = content.continueReading != null && !menu.hasContinue
        PageSection(top = if (hasBoxAbove) GhemotocSpace.small else GhemotocSpace.large) { TogetherRow(actions.openTogether) }
    }
}

/** The newest chapters of followed writers and stories. */
private fun LazyListScope.newChapters(stories: List<StoryCardAnswer>, actions: HomeActions) {
    item(key = "new-heading") {
        PageSection(top = GhemotocSpace.section) { SectionTitle(stringResource(Res.string.appHome__newChapters)) }
    }
    pageRows(stories, key = { it.id }) { story ->
        StoryRow(
            story,
            meta = metaLine(story.writer.shownName, partCount(story)),
            onOpen = { actions.openStory(story.slug) },
            end = timeAtEnd(story.lastChapterPublishedAt),
        )
    }
}

/** A visitor's page: the passage and the two shelves. The ways in stand in the bar at the foot. */
@Composable
private fun VisitorHome(content: HomeContent.Visitor, actions: HomeActions) = PageList {
    if (content.passage != null) {
        item(key = "passage") { PageSection { PassageCard(content.passage, actions.openChapter) } }
    }
    homeShelves(content.shelves, actions)
}

/** Trending, or one line on a quiet week, then the completed stories; a shelf of one to four doesn't show. */
private fun LazyListScope.homeShelves(shelves: HomeShelves, actions: HomeActions) {
    if (shelves.trending.stories.isEmpty()) {
        item(key = "trending") {
            PageSection(top = GhemotocSpace.section) { StartMessage(stringResource(Res.string.common__website__noTrendingYet), tile = GhemotocIcons.Home) }
        }
    } else if (!shelves.trending.isTooSmall) {
        item(key = "trending") { HomeShelf(stringResource(Res.string.common__website__trending), shelves.trending, actions) }
    }
    if (shelves.completed.isTooSmall) return
    item(key = "completed") { HomeShelf(stringResource(Res.string.common__website__completed), shelves.completed, actions) }
}

/** A shelf of Home. */
@Composable
private fun HomeShelf(title: String, content: StoryShelfContent, actions: HomeActions) =
    ShelfSection(title, content, onOpenStory = { actions.openStory(it.slug) }, onOpenList = { actions.openList(it) })

/** Grey blocks in the shape of the card, the section's name and the rows (board X39). */
@Composable
internal fun ColumnScope.HomeSkeleton() {
    if (!LocalSideMenu.current.hasContinue) {
        SkeletonBlock(Modifier.fillMaxWidth().height(GhemotocSize.placeholderCard), RoundedCornerShape(GhemotocRadii.card))
    }
    SkeletonBlock(
        Modifier.padding(top = GhemotocSpace.section, bottom = GhemotocSpace.small)
            .fillMaxWidth(0.4f).height(GhemotocSize.placeholderSectionTitle),
    )
    repeat(WAITING_ROWS) { row ->
        Column(Modifier.padding(vertical = GhemotocSpace.medium)) {
            // Every other title is shorter, as real ones are.
            SkeletonBlock(Modifier.fillMaxWidth(if (row % 2 == 0) 0.6f else 0.45f).height(GhemotocSize.placeholderLine))
            SkeletonBlock(Modifier.padding(top = GhemotocSpace.small).fillMaxWidth(0.35f).height(GhemotocSize.placeholderMeta))
        }
    }
}
