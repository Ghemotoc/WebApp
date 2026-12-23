/*
 * Search before anything is searched: the recent searches and the kinds of writing (APPS-HUB-5;
 * board A07).
 * Who calls it: SearchPage.
 * What it calls next: SearchActions.
 */
package tech.ghemotoc.ui.search

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.browse.KindTiles
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.SectionHeading
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSearch__browse
import tech.ghemotoc.ui.resources.appSearch__recent
import tech.ghemotoc.ui.resources.search__recent__remove
import tech.ghemotoc.ui.stories.ForwardArrow
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The sections; without a recent search the page starts with Browse. */
internal fun LazyListScope.searchStart(recent: List<String>, actions: SearchActions) {
    if (recent.isNotEmpty()) {
        item(key = "recent") { PageSection { SectionHeading(stringResource(Res.string.appSearch__recent)) } }
        items(recent, key = { "recent-$it" }) { term ->
            PageSection(top = GhemotocSpace.none) {
                RecentRow(term, onSearch = { actions.searchFor(term) }, onRemove = { actions.removeRecent(term) })
            }
        }
    }
    item(key = "browse") {
        PageSection(top = if (recent.isEmpty()) GhemotocSpace.large else GhemotocSpace.section) {
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
                BrowseHeading(onOpen = actions.browse)
                KindTiles(onOpen = { actions.openList(StoryListKind.Category, it) })
            }
        }
    }
}

/** One earlier search: a tap searches again, the cross takes it off the list. */
@Composable
private fun RecentRow(term: String, onSearch: () -> Unit, onRemove: () -> Unit) {
    val colors = GhemotocTokens.colors
    Column {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Row(
                Modifier
                    .weight(1f)
                    .heightIn(min = GhemotocSize.rowShort)
                    .clickable(role = Role.Button, onClick = onSearch)
                    .padding(vertical = GhemotocSpace.small),
                horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.large),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Icon(GhemotocIcons.History, contentDescription = null, Modifier.size(GhemotocSize.iconLarge), tint = colors.meta)
                Text(term, style = GhemotocText.body, color = colors.heading)
            }
            IconButton(onClick = onRemove) { CrossIcon(stringResource(Res.string.search__recent__remove, term)) }
        }
        HorizontalDivider(color = colors.border)
    }
}

/** "Browse", a heading that opens the whole page (board A04). */
@Composable
private fun BrowseHeading(onOpen: () -> Unit) {
    Row(
        Modifier.heightIn(min = GhemotocSize.touch).clickable(role = Role.Button, onClick = onOpen),
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        SectionHeading(stringResource(Res.string.appSearch__browse), Modifier.weight(1f))
        ForwardArrow()
    }
}
