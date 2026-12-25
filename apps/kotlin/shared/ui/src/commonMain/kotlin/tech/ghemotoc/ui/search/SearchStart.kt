/*
 * Search before anything is searched: the recent searches and the ways to browse (APPS-HUB-5;
 * S1-E16-18b; board A07).
 * Who calls it: SearchPage.
 * What it calls next: SearchActions.
 */
package tech.ghemotoc.ui.search

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.material3.Icon
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ChipRow
import tech.ghemotoc.ui.components.IconButtonBox
import tech.ghemotoc.ui.components.LinkChip
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.RowLook
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSearch__browse
import tech.ghemotoc.ui.resources.appSearch__recent
import tech.ghemotoc.ui.resources.appSearch__todaysPicks
import tech.ghemotoc.ui.resources.search__recent__remove
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.listTitle
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The kinds of writing, in the board's order, by their names in the database. */
private val BROWSE_KINDS = listOf("fiction", "poetry", "plays", "nonfiction_essays")

/** The sections; without a recent search the page starts with Browse. */
internal fun LazyListScope.searchStart(recent: List<String>, actions: SearchActions) {
    if (recent.isNotEmpty()) {
        item(key = "recent") { PageSection { SectionTitle(stringResource(Res.string.appSearch__recent)) } }
        pageRows(recent, key = { "recent-$it" }) { term ->
            RecentRow(term, onSearch = { actions.searchFor(term) }, onRemove = { actions.removeRecent(term) })
        }
    }
    browseChips(actions)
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
        before = { Icon(GhemotocIcons.History, contentDescription = null, Modifier.size(GhemotocSize.icon), tint = colors.meta) },
        after = { IconButtonBox(onRemove) { CrossIcon(stringResource(Res.string.search__recent__remove, term)) } },
    )
}
