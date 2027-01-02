/*
 * Search before anything is searched: the recent searches, the popular tags and the ways to browse
 * (APPS-HUB-5; S1-E16-18b; board A07). The tags follow the website's page (S1-E16-112).
 * Who calls it: SearchPage.
 * What it calls next: SearchActions.
 */
package tech.ghemotoc.ui.search

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.Dp
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.AppIcon
import tech.ghemotoc.ui.components.ChipRow
import tech.ghemotoc.ui.components.IconButtonBox
import tech.ghemotoc.ui.components.LinkChip
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.RowLook
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSearch__browse
import tech.ghemotoc.ui.resources.appSearch__recent
import tech.ghemotoc.ui.resources.appSearch__todaysPicks
import tech.ghemotoc.ui.resources.search__recent__remove
import tech.ghemotoc.ui.resources.search__results__stories
import tech.ghemotoc.ui.resources.search__trending__heading
import tech.ghemotoc.ui.resources.search__trending__tag
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.listTitle
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The kinds of writing, in the board's order, by their names in the database. */
private val BROWSE_KINDS = listOf("fiction", "poetry", "plays", "nonfiction_essays")

/** The sections; one with nothing in it is left out. */
internal fun LazyListScope.searchStart(recent: List<String>, trending: List<String>, actions: SearchActions) {
    if (recent.isNotEmpty()) {
        item(key = "recent") { PageSection { SectionTitle(stringResource(Res.string.appSearch__recent)) } }
        pageRows(recent, key = { "recent-$it" }) { term ->
            RecentRow(term, onSearch = { actions.searchFor(term) }, onRemove = { actions.removeRecent(term) })
        }
    }
    trendingChips(trending, actions)
    browseChips(actions)
}

/** "Trending tags": a tap searches for the tag. */
private fun LazyListScope.trendingChips(tags: List<String>, actions: SearchActions) {
    if (tags.isEmpty()) return
    item(key = "trending") {
        TagSection(stringResource(Res.string.search__trending__heading), GhemotocSpace.section) {
            tags.forEach { tag -> LinkChip(stringResource(Res.string.search__trending__tag, tag), { actions.searchFor("#$tag") }) }
        }
    }
}

/** The tags that match what is being typed, each with how many stories have it. */
internal fun LazyListScope.typedTagRows(tags: List<FoundTag>, actions: SearchActions) {
    if (tags.isEmpty()) return
    item(key = "typed-tags") {
        PageSection(top = GhemotocSpace.tiny) {
            ChipRow {
                tags.forEach { tag ->
                    val name = stringResource(Res.string.search__trending__tag, tag.name)
                    val count = pluralStringResource(Res.plurals.search__results__stories, tag.storyCount, tag.storyCount)
                    LinkChip(metaLine(name, count), { actions.searchFor("#${tag.name}") })
                }
            }
        }
    }
}

/** A heading over a row of chips. */
@Composable
private fun TagSection(heading: String, top: Dp, chips: @Composable () -> Unit) {
    PageSection(top = top) {
        Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
            SectionTitle(heading)
            ChipRow { chips() }
        }
    }
}

/** "Browse" and a chip for each way in: the picks, the kinds of writing and the classics. */
internal fun LazyListScope.browseChips(actions: SearchActions) {
    item(key = "browse") {
        PageSection(top = GhemotocSpace.section) {
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
                SectionTitle(stringResource(Res.string.appSearch__browse))
                ChipRow {
                    LinkChip(stringResource(Res.string.appSearch__todaysPicks), actions.browse)
                    BROWSE_KINDS.forEach { slug ->
                        LinkChip(listTitle(StoryListKind.Category, slug), { actions.openList(StoryListKind.Category, slug) })
                    }
                    LinkChip(listTitle(StoryListKind.Classics), actions.openClassics)
                }
            }
        }
    }
}

/** One earlier search: a tap searches again, the cross takes it off the list. */
@Composable
private fun RecentRow(term: String, onSearch: () -> Unit, onRemove: () -> Unit) {
    val colors = GhemotocTokens.colors
    ListRow(
        term,
        line = null,
        look = RowLook(GhemotocText.body, colors.heading, GhemotocText.meta),
        onOpen = onSearch,
        before = { AppIcon(GhemotocIcons.History, spokenName = null, tint = colors.meta) },
        after = { IconButtonBox(onRemove) { CrossIcon(stringResource(Res.string.search__recent__remove, term)) } },
    )
}
