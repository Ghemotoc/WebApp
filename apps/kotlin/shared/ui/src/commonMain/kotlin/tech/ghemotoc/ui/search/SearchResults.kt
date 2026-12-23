/*
 * What a search found: stories, writers, a tag's stories, or nothing (APPS-HUB-5; boards A08, X09
 * and X41). The Forums tab joins them once the app has forums.
 * Who calls it: SearchPage.
 * What it calls next: SearchActions; the story and writer pages through them.
 */
package tech.ghemotoc.ui.search

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.PrimaryTabRow
import androidx.compose.material3.Tab
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.people.PersonRow
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSearch__browse
import tech.ghemotoc.ui.resources.appSearch__checkSpelling
import tech.ghemotoc.ui.resources.appSearch__searchFor
import tech.ghemotoc.ui.resources.appSearch__tag
import tech.ghemotoc.ui.resources.discovery__seeAll__clearFilters
import tech.ghemotoc.ui.resources.discovery__seeAll__tagEmpty
import tech.ghemotoc.ui.resources.search__page__heading
import tech.ghemotoc.ui.resources.search__results__stories
import tech.ghemotoc.ui.resources.search__results__writerHandle
import tech.ghemotoc.ui.resources.search__stories__none
import tech.ghemotoc.ui.resources.search__stories__noneFiltered
import tech.ghemotoc.ui.resources.search__tabs__noneWriters
import tech.ghemotoc.ui.resources.search__tabs__stories
import tech.ghemotoc.ui.resources.search__tabs__writers
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.Listed
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.MoreFoot
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.stories.SortMenu
import tech.ghemotoc.ui.stories.StoryListControls
import tech.ghemotoc.ui.stories.StoryRow
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.storyCount
import tech.ghemotoc.ui.stories.storyFacts
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The results of a search, tab by tab. A tag has stories only, so it has no tabs. */
internal fun LazyListScope.searchResults(results: SearchResults, actions: SearchActions) {
    if (results.searched.isTag) {
        item(key = "tag") { TagHead(results) }
        item(key = "sort") {
            PageSection(top = GhemotocSpace.tiny) { results.request?.let { SortMenu(it, actions.changeStories) } }
        }
        foundStories(results, actions)
        return
    }
    item(key = "tabs") { ResultTabs(results.tab, actions.openTab) }
    when (results.tab) {
        SearchTab.Stories -> {
            item(key = "filters") {
                PageSection(top = GhemotocSpace.small) {
                    results.request?.let { StoryListControls(it, actions.changeStories, results.moods) }
                }
            }
            foundStories(results, actions)
        }
        SearchTab.Writers -> foundWriters(results, actions)
    }
}

/** Stories | Writers. */
@Composable
private fun ResultTabs(open: SearchTab, onOpen: (SearchTab) -> Unit) {
    PageSection(top = GhemotocSpace.none) {
        PrimaryTabRow(selectedTabIndex = open.ordinal, containerColor = GhemotocTokens.colors.paper) {
            SearchTab.entries.forEach { tab ->
                val name = when (tab) {
                    SearchTab.Stories -> Res.string.search__tabs__stories
                    SearchTab.Writers -> Res.string.search__tabs__writers
                }
                Tab(
                    selected = tab == open,
                    onClick = { onOpen(tab) },
                    text = { Text(stringResource(name), style = GhemotocText.button) },
                    // The main button's raspberry is too dark for words on black, so the link colour.
                    selectedContentColor = GhemotocTokens.colors.link,
                    unselectedContentColor = GhemotocTokens.colors.meta,
                )
            }
        }
    }
}

/** "Tag", its name and how many stories use it. */
@Composable
private fun TagHead(results: SearchResults) {
    PageSection {
        Column {
            Text(
                stringResource(Res.string.appSearch__tag),
                style = GhemotocText.meta,
                color = GhemotocTokens.colors.meta,
            )
            SectionTitle(results.searched.words)
            val stories = results.stories
            if (stories is ScreenState.Ready) {
                Text(
                    storyCount(stories.value.total),
                    style = GhemotocText.meta,
                    color = GhemotocTokens.colors.meta,
                )
            }
        }
    }
}

/** The stories, or why there are none. */
private fun LazyListScope.foundStories(results: SearchResults, actions: SearchActions) =
    foundItems(results.stories, results.failedTries, "stories", actions.tryStoriesAgain, actions.moreStories, empty = {
        NoStories(results, actions)
    }) { listed ->
        items(listed.items, key = { it.id }) { story ->
            PageSection(top = GhemotocSpace.none) { StoryRow(story, storyFacts(story), onOpen = { actions.openStory(story.slug) }) }
        }
    }

/** The writers, or that there are none. */
private fun LazyListScope.foundWriters(results: SearchResults, actions: SearchActions) =
    foundItems(results.writers, results.failedTries, "writers", actions.tryWritersAgain, actions.moreWriters, empty = {
        StartMessage(
            stringResource(Res.string.search__tabs__noneWriters, results.searched.words),
            stringResource(Res.string.appSearch__checkSpelling),
            Modifier.padding(top = GhemotocSpace.section),
        ) { QuietButton(stringResource(Res.string.appSearch__browse), actions.browse) }
    }) { listed ->
        items(listed.items, key = { "writer-${it.handle}" }) { writer ->
            PageSection(top = GhemotocSpace.none) {
                PersonRow(writer.shownName, writer.handle, writerFacts(writer), onOpen = { actions.openWriter(writer.handle) })
            }
        }
    }

/**
 * One tab's list in each of its states.
 *
 * @param key tells the two tabs' states apart.
 * @param empty what to say when nothing was found.
 * @param rows the rows of a list with something in it.
 */
private fun <Item> LazyListScope.foundItems(
    state: ScreenState<Listed<Item>>,
    failedTries: Int,
    key: String,
    onTryAgain: () -> Unit,
    onMore: () -> Unit,
    empty: @Composable () -> Unit,
    rows: LazyListScope.(Listed<Item>) -> Unit,
) {
    when (state) {
        ScreenState.Loading, ScreenState.Empty -> item(key = "$key-loading") {
            PageSection { LoadingPlaceholder(stringResource(Res.string.search__page__heading)) { RowsSkeleton() } }
        }
        is ScreenState.Problem -> item(key = "$key-problem") {
            PageSection { CouldNotLoad(state.problem, failedTries, onTryAgain) }
        }
        is ScreenState.Ready -> {
            if (state.value.items.isEmpty()) item(key = "$key-none") { PageSection { empty() } }
            rows(state.value)
            if (state.value.hasMore) item(key = "$key-more") {
                PageSection(top = GhemotocSpace.none) { MoreFoot(state.value.items.size, state.value.hasMoreFailed, onMore) }
            }
        }
    }
}

/** Nothing found: the words it may have meant, the filters to take off, or Browse. */
@Composable
private fun NoStories(results: SearchResults, actions: SearchActions) {
    val words = results.searched.words
    val request = results.request
    if (request != null && request.isFiltered) {
        StartMessage(stringResource(Res.string.search__stories__noneFiltered), modifier = Modifier.padding(top = GhemotocSpace.section)) {
            QuietButton(
                stringResource(Res.string.discovery__seeAll__clearFilters),
                onClick = { actions.changeStories(request.withoutFilters()) },
            )
        }
        return
    }
    val title = if (results.searched.isTag) Res.string.discovery__seeAll__tagEmpty else Res.string.search__stories__none
    StartMessage(
        stringResource(title, words),
        stringResource(Res.string.appSearch__checkSpelling),
        Modifier.padding(top = GhemotocSpace.section),
    ) {
        if (results.suggestion != null) {
            MainButton(
                stringResource(Res.string.appSearch__searchFor, results.suggestion),
                onClick = { actions.searchFor(results.suggestion) },
            )
        }
        QuietButton(stringResource(Res.string.appSearch__browse), actions.browse)
    }
}

/** "@inkwolf · 3 stories"; a writer without a pen name shows the username once. */
@Composable
private fun writerFacts(writer: FoundWriter): String {
    val username = stringResource(Res.string.search__results__writerHandle, writer.handle)
    val count = pluralStringResource(Res.plurals.search__results__stories, writer.storyCount, writer.storyCount)
    return metaLine(username.takeUnless { it == writer.shownName }, count)
}

/** Grey blocks in the shape of four rows. */
@Composable
internal fun ColumnScope.RowsSkeleton() {
    repeat(4) {
        Column(Modifier.padding(vertical = GhemotocSpace.medium), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
            SkeletonBlock(Modifier.fillMaxWidth(0.6f).height(GhemotocSize.placeholderRowTitle))
            SkeletonBlock(Modifier.fillMaxWidth(0.4f).height(GhemotocSize.placeholderMeta))
        }
    }
}
