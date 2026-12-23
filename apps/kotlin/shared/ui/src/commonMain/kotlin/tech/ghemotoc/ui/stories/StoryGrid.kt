/*
 * Covers in rows of three on a phone, more on a wider window (APPS-HUB-5; boards A05 and A06).
 * Who calls it: StoryListScreen.
 * What it calls next: CoverCard, the shelf's own card.
 */
package tech.ghemotoc.ui.stories

import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyGridScope
import androidx.compose.foundation.lazy.grid.itemsIndexed
import androidx.compose.ui.unit.dp
import tech.ghemotoc.ui.covers.CoverChoice

/** As many columns as fit; three on every phone from 360 dp wide. */
internal val CoverColumns = GridCells.Adaptive(minSize = 100.dp)

/** The space between two covers of a line. */
internal val CoverGap = 12.dp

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
    // The cover takes its column's width, whatever the window's.
    BoxWithConstraints { CoverCard(story, covers[index], maxWidth, onOpen = { onOpen(story) }) }
}
