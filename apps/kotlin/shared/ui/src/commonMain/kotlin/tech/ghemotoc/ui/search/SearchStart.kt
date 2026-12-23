/*
 * Search before anything is searched: the recent searches and the kinds of writing (APPS-HUB-5;
 * board A07).
 * Who calls it: SearchPage.
 * What it calls next: SearchActions.
 */
package tech.ghemotoc.ui.search

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.browse.KindTiles
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.RowLook
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSearch__browse
import tech.ghemotoc.ui.resources.appSearch__recent
import tech.ghemotoc.ui.resources.search__recent__remove
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The sections; without a recent search the page starts with Browse. */
internal fun LazyListScope.searchStart(recent: List<String>, actions: SearchActions) {
    if (recent.isNotEmpty()) {
        item(key = "recent") { PageSection { SectionTitle(stringResource(Res.string.appSearch__recent)) } }
        items(recent, key = { "recent-$it" }) { term ->
            PageSection(top = GhemotocSpace.none) {
                RecentRow(term, onSearch = { actions.searchFor(term) }, onRemove = { actions.removeRecent(term) })
            }
        }
    }
    item(key = "browse") {
        // The title is a button as tall as a finger, with room of its own above and under its words.
        PageSection(top = if (recent.isEmpty()) GhemotocSpace.tiny else GhemotocSpace.medium) {
            Column {
                SectionTitle(stringResource(Res.string.appSearch__browse), count = null, onOpen = actions.browse)
                KindTiles(onOpen = { actions.openList(StoryListKind.Category, it) })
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
        after = { IconButton(onClick = onRemove) { CrossIcon(stringResource(Res.string.search__recent__remove, term)) } },
    )
}
