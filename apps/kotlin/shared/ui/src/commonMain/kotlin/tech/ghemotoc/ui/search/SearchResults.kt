/*
 * What a search found: stories, writers, threads and posts, spaces, a tag's stories, or nothing
 * (APPS-HUB-5; S1-E16-18b; boards A08, X09, B26d and X41; Together and Spaces since S1-E16-39).
 * Who calls it: SearchPage.
 * What it calls next: SearchActions; the story, writer, thread and space pages.
 */
package tech.ghemotoc.ui.search

import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.state.Listed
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
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.TabsRow
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.forums.FoundRow
import tech.ghemotoc.ui.people.PersonRow
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSearch__checkSpelling
import tech.ghemotoc.ui.resources.appSearch__searchFor
import tech.ghemotoc.ui.resources.discovery__seeAll__clearFilters
import tech.ghemotoc.ui.resources.discovery__seeAll__tagEmpty
import tech.ghemotoc.ui.resources.search__results__stories
import tech.ghemotoc.ui.resources.search__results__writerHandle
import tech.ghemotoc.ui.resources.search__stories__none
import tech.ghemotoc.ui.resources.search__stories__noneFiltered
import tech.ghemotoc.ui.resources.search__tabs__noneSpaces
import tech.ghemotoc.ui.resources.search__tabs__noneTogether
import tech.ghemotoc.ui.resources.search__tabs__noneWriters
import tech.ghemotoc.ui.resources.search__tabs__spaces
import tech.ghemotoc.ui.resources.search__tabs__stories
import tech.ghemotoc.ui.resources.search__tabs__together
import tech.ghemotoc.ui.resources.search__tabs__writers
import tech.ghemotoc.ui.spaces.SpaceRow
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.stories.StoryListHead
import tech.ghemotoc.ui.stories.StoryRow
import tech.ghemotoc.ui.stories.foundCount
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.storyFacts
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace

/**
 * The results of a search, tab by tab. A tag has stories only, so it has no tabs.
 *
 * @param onOpenFilter opens the Filter window.
 */
internal fun LazyListScope.searchResults(
    results: SearchResults,
    actions: SearchActions,
    onOpenFilter: () -> Unit,
    isCountOnTabs: Boolean = true,
    onTabsMeasured: (isCountOnTabs: Boolean) -> Unit = {},
) {
    if (!results.searched.isTag) item(key = "tabs") { PageSection { ResultTabs(results, actions.openTab, onTabsMeasured) } }
    when (results.tab) {
        SearchTab.Stories -> {
            // A search without a story has nothing to filter; one that filters left empty has.
            val hasFilter = results.storyTotal != 0 || results.request?.isFiltered == true
            if (hasFilter) item(key = "head") {
                PageSection(top = GhemotocSpace.tiny) {
                    // The head says the number only when no tab does: a tag has no tabs, and narrow
                    // tabs show their words alone.
                    val count = if (results.searched.isTag || !isCountOnTabs) foundCount(results.storyTotal) else null
                    results.filter(actions)?.let { StoryListHead(it, count, onOpenFilter) }
                }
            }
            foundStories(results, actions)
            if (!hasFilter) browseChips(actions)
        }
        SearchTab.Writers -> foundWriters(results, actions)
        SearchTab.Together -> foundTogether(results, actions)
        SearchTab.Spaces -> foundSpaces(results, actions)
    }
}

/** "Stories 24 | Writers 1 | Together 20+ | Spaces 0", as on the website (S1-E16-112). */
@Composable
private fun ResultTabs(results: SearchResults, onOpen: (SearchTab) -> Unit, onMeasured: (isCountOnTabs: Boolean) -> Unit) {
    val counts = listOf(
        countWords(results.stories),
        countWords(results.writers),
        // The forums' search gives no total, so more to come shows as "20+".
        countWords(results.together, isTotalKnown = false),
        countWords(results.spaces),
    )
    val names = listOf(
        Res.string.search__tabs__stories,
        Res.string.search__tabs__writers,
        Res.string.search__tabs__together,
        Res.string.search__tabs__spaces,
    ).map { stringResource(it) }
    val counted = names.mapIndexed { index, name -> listOf(name, counts[index]).filter { it.isNotEmpty() }.joinToString(" ") }
    TabsRow(
        counted,
        results.tab.ordinal,
        onPick = { onOpen(SearchTab.entries[it]) },
        words = names,
        onWordsOnly = { onMeasured(!it) },
    )
}

/** A tab's count, or nothing while its list is still on its way. */
internal fun <T> countWords(list: ScreenState<Listed<T>>, isTotalKnown: Boolean = true): String {
    val listed = (list as? ScreenState.Ready)?.value ?: return ""
    return when {
        isTotalKnown -> listed.total.toString()
        listed.hasMore -> "${listed.items.size}+"
        else -> listed.items.size.toString()
    }
}

/** The stories, or why there are none. */
private fun LazyListScope.foundStories(results: SearchResults, actions: SearchActions) =
    foundItems(results.stories, results.failedTries, "stories", actions.tryAgain, actions.more, empty = {
        NoStories(results, actions)
    }) { listed ->
        pageRows(listed.items, key = { it.id }) { story ->
            StoryRow(story, storyFacts(story), onOpen = { actions.openStory(story.slug) })
        }
    }

/** The writers, or that there are none. */
private fun LazyListScope.foundWriters(results: SearchResults, actions: SearchActions) =
    foundItems(results.writers, results.failedTries, "writers", actions.tryAgain, actions.more, empty = {
        NothingIn(Res.string.search__tabs__noneWriters, results)
    }) { listed ->
        pageRows(listed.items, key = { "writer-${it.handle}" }) { writer ->
            PersonRow(writer.shownName, writer.handle, writerFacts(writer), onOpen = { actions.openWriter(writer.handle) })
        }
    }

/** The threads and posts, best match first, or that there are none. */
private fun LazyListScope.foundTogether(results: SearchResults, actions: SearchActions) =
    foundItems(results.together, results.failedTries, "together", actions.tryAgain, actions.more, empty = {
        NothingIn(Res.string.search__tabs__noneTogether, results)
    }) { listed ->
        pageRows(listed.items, key = { "together-${it.id}" }) { FoundRow(it, results.searched.words) }
    }

/** The spaces, or that there are none. */
private fun LazyListScope.foundSpaces(results: SearchResults, actions: SearchActions) =
    foundItems(results.spaces, results.failedTries, "spaces", actions.tryAgain, actions.more, empty = {
        NothingIn(Res.string.search__tabs__noneSpaces, results)
    }) { listed ->
        pageRows(listed.items, key = { "space-${it.slug}" }) { SpaceRow(it, onOpen = { actions.openSpace(it.slug) }) }
    }

/** "No spaces match “salt”.", with what to try. */
@Composable
private fun NothingIn(title: StringResource, results: SearchResults) = StartMessage(
    stringResource(title, results.searched.words),
    stringResource(Res.string.appSearch__checkSpelling),
    Modifier.padding(top = GhemotocSpace.section),
)

/** Nothing found: the words it may have meant, or the filters to take off. */
@Composable
private fun NoStories(results: SearchResults, actions: SearchActions) {
    val words = results.searched.words
    val request = results.request
    if (request != null && request.isFiltered) {
        StartMessage(stringResource(Res.string.search__stories__noneFiltered), modifier = Modifier.padding(top = GhemotocSpace.section)) {
            ButtonGroup {
                QuietButton(
                    stringResource(Res.string.discovery__seeAll__clearFilters),
                    onClick = { actions.changeStories(request.withoutFilters()) },
                )
            }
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
            ButtonGroup {
                QuietButton(
                    stringResource(Res.string.appSearch__searchFor, results.suggestion),
                    onClick = { actions.searchFor(results.suggestion) },
                )
            }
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
