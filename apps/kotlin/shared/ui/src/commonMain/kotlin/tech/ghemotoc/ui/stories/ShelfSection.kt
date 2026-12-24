/*
 * A named shelf: the list's name with how many it holds, which opens the whole list, and its
 * covers under it (S1-E16-17a; Home and Browse each had their own before).
 * Who calls it: Home, Browse and Classics; the page of writing prompts, for the covers alone.
 * What it calls next: SectionTitle and StoryShelf.
 */
package tech.ghemotoc.ui.stories

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import tech.ghemotoc.ui.components.LocalHasLineUnder
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.theme.GhemotocSpace

/** How many stories a shelf shows with large text (Sasha's rules, 23 Dec 2026). */
private const val SHELF_ROWS = 5

/**
 * The shelf under its [title]; the covers scroll to the screen's edge.
 *
 * @param onOpenStory opens a story's page.
 * @param onOpenList opens the whole list.
 */
@Composable
internal fun ShelfSection(
    title: String,
    content: StoryShelfContent,
    onOpenStory: (StoryCardAnswer) -> Unit,
    onOpenList: (StoryListRequest) -> Unit,
) {
    val openList = { onOpenList(content.request) }
    Column(
        Modifier
            .fillMaxWidth()
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
            // The title is a button as tall as a finger, with room of its own above its words.
            .padding(top = GhemotocSpace.medium),
    ) {
        SectionTitle(title, content.total.toString(), openList, Modifier.padding(horizontal = GhemotocSpace.pageMargin))
        val viewMore = ViewMore(title, content.total, openList).takeIf { content.hasMore }
        ShelfCovers(content.stories, onOpenStory, rowsAtMost = SHELF_ROWS, viewMore)
    }
}

/**
 * The covers alone, for a page that writes its own words above them.
 *
 * The words on a cover can't grow, so with large text they are a list with title and writer.
 *
 * @param rowsAtMost how many that list shows: fewer where the shelf's name opens the rest.
 */
@Composable
internal fun ShelfCovers(
    stories: List<StoryCardAnswer>,
    onOpen: (StoryCardAnswer) -> Unit,
    rowsAtMost: Int = SHELF_SIZE,
    viewMore: ViewMore? = null,
) {
    if (hasLargeText()) {
        ShelfRows(stories.take(rowsAtMost), onOpen)
    } else {
        StoryShelf(stories, edge = GhemotocSpace.pageMargin, onOpen = onOpen, viewMore = viewMore)
    }
}

/** The shelf as rows with title and writer. */
@Composable
private fun ShelfRows(shown: List<StoryCardAnswer>, onOpen: (StoryCardAnswer) -> Unit) {
    Column(Modifier.padding(horizontal = GhemotocSpace.pageMargin)) {
        shown.forEachIndexed { index, story ->
            CompositionLocalProvider(LocalHasLineUnder provides (index < shown.lastIndex)) {
                StoryRow(story, meta = story.writer.shownName, onOpen = { onOpen(story) })
            }
        }
    }
}
