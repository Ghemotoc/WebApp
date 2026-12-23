/*
 * Covers in lines of three on a phone, more on a wider window (APPS-HUB-5; boards A05 and A06).
 * Who calls it: StoryListScreen.
 * What it calls next: CoverCard, the shelf's own card.
 */
package tech.ghemotoc.ui.stories

import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyGridScope
import androidx.compose.foundation.lazy.grid.itemsIndexed
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import tech.ghemotoc.ui.covers.CoverChoice
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace

/** Covers of the shelf's size, from margin to margin. */
internal val CoverColumns: GridCells
    @Composable get() = CoverCells(GhemotocSize.coverShelf, GhemotocSpace.gridCovers)

/**
 * The covers of a list.
 *
 * @param covers one for each story, chosen together so neighbours differ.
 */
internal fun LazyGridScope.storyGrid(
    stories: List<StoryCardAnswer>,
    covers: List<CoverChoice>,
    onOpen: (StoryCardAnswer) -> Unit,
) = itemsIndexed(stories, key = { _, story -> story.id }) { index, story ->
    // The cover takes its column's width, whatever the window's. The gap under it belongs to the cover,
    // because the rows of the same page stand without one.
    BoxWithConstraints(Modifier.padding(bottom = GhemotocSpace.section)) {
        CoverCard(story, covers[index], maxWidth, onOpen = { onOpen(story) })
    }
}
