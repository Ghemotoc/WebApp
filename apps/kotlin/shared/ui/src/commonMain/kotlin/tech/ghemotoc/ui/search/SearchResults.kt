/*
 * What a search found: stories, writers, a tag's stories, or nothing (APPS-HUB-5; S1-E16-18b;
 * boards A08, X09, B26d and X41). The Forums tab joins them once the app has forums.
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
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.TabsRow
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.people.PersonRow
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSearch__checkSpelling
import tech.ghemotoc.ui.resources.appSearch__searchFor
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
import tech.ghemotoc.ui.stories.StoryListHead
import tech.ghemotoc.ui.stories.StoryRow
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.storyCount
import tech.ghemotoc.ui.stories.storyFacts
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace

/**
 * The results of a search, tab by tab. A tag has stories only, so it has no tabs.
 *
 * @param onOpenFilter opens the Filter window.
 */
internal fun LazyListScope.searchResults(results: SearchResults, actions: SearchActions, onOpenFilter: () -> Unit) {
    if (!results.searched.isTag) item(key = "tabs") { PageSection { ResultTabs(results.tab, actions.openTab) } }
    when (results.tab) {
        SearchTab.Stories -> {
            // A search without a story has nothing to filter; one that filters left empty has.
            val hasFilter = results.storyTotal != 0 || results.request?.isFiltered == true
            if (hasFilter) item(key = "head") {
                PageSection(top = GhemotocSpace.tiny) {
                    results.filter(actions)?.let { StoryListHead(it, results.storyTotal, onOpenFilter) }
                }
            }
            foundStories(results, actions)
            if (!hasFilter) browseChips(actions)
        }
        SearchTab.Writers -> foundWriters(results, actions)
    }
}

/** Stories | Writers. */
@Composable
private fun ResultTabs(open: SearchTab, onOpen: (SearchTab) -> Unit) {
    val names = listOf(stringResource(Res.string.search__tabs__stories), stringResource(Res.string.search__tabs__writers))
    TabsRow(names, open.ordinal, onPick = { onOpen(SearchTab.entries[it]) })
}

/** The stories, or why there are none. */
private fun LazyListScope.foundStories(results: SearchResults, actions: SearchActions) =
    foundItems(results.stories, results.failedTries, "stories", actions.tryStoriesAgain, actions.moreStories, empty = {
        NoStories(results, actions)
    }) { listed ->
        pageRows(listed.items, key = { it.id }) { story ->
            StoryRow(story, storyFacts(story), onOpen = { actions.openStory(story.slug) })
        }
    }

/** The writers, or that there are none. */
private fun LazyListScope.foundWriters(results: SearchResults, actions: SearchActions) =
    foundItems(results.writers, results.failedTries, "writers", actions.tryWritersAgain, actions.moreWriters, empty = {
        StartMessage(
            stringResource(Res.string.search__tabs__noneWriters, results.searched.words),
            stringResource(Res.string.appSearch__checkSpelling),
            Modifier.padding(top = GhemotocSpace.section),
        )
    }) { listed ->
        pageRows(listed.items, key = { "writer-${it.handle}" }) { writer ->
            PersonRow(writer.shownName, writer.handle, writerFacts(writer), onOpen = { actions.openWriter(writer.handle) })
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

/** Nothing found: the words it may have meant, or the filters to take off. */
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
            QuietButton(
                stringResource(Res.string.appSearch__searchFor, results.suggestion),
                onClick = { actions.searchFor(results.suggestion) },
            )
        }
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
