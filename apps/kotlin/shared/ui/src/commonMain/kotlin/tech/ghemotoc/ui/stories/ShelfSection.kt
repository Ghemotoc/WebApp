/*
 * A named shelf: the list's name with how many it holds, which opens the whole list, and its
 * covers under it (S1-E16-17a; Home and Browse each had their own before).
 * Who calls it: Home, Browse and Classics.
 * What it calls next: SectionTitle and StoryShelf.
 */
package tech.ghemotoc.ui.stories

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import tech.ghemotoc.ui.components.LocalHasLineUnder
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.components.hasSideMenu
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace

/** How many stories a shelf shows with large text (Sasha's rules, 23 Dec 2026). */
private const val SHELF_ROWS = 5

/**
 * The shelf under its [title].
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
    val margin = GhemotocSpace.pageMargin
    val isPhone = !hasSideMenu(windowSize())
    Box(
        Modifier.fillMaxWidth().windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal)),
        contentAlignment = Alignment.TopCenter,
    ) {
        // The title is a button as tall as a finger, with room of its own above its words.
        Column(Modifier.widthIn(max = GhemotocSize.columnMax + margin * 2).padding(top = GhemotocSpace.medium)) {
            SectionTitle(title, content.total.toString(), openList, Modifier.padding(horizontal = margin))
            // The words on a cover can't grow, so with large text the shelf is a short list.
            if (hasLargeText()) return@Column ShelfRows(content.stories, onOpenStory)
            StoryShelf(
                content.stories,
                // A phone's covers scroll to the screen's edge; a tablet's stay in the page's column.
                edge = if (isPhone) margin else GhemotocSpace.none,
                onOpen = onOpenStory,
                if (isPhone) Modifier else Modifier.padding(horizontal = margin),
                viewMore = ViewMore(title, content.total, openList).takeIf { content.hasMore },
            )
        }
    }
}

/** The shelf as rows with title and writer; its name above them still opens the whole list. */
@Composable
private fun ShelfRows(stories: List<StoryCardAnswer>, onOpen: (StoryCardAnswer) -> Unit) {
    val shown = stories.take(SHELF_ROWS)
    Column(Modifier.padding(horizontal = GhemotocSpace.pageMargin)) {
        shown.forEachIndexed { index, story ->
            CompositionLocalProvider(LocalHasLineUnder provides (index < shown.lastIndex)) {
                StoryRow(story, meta = story.writer.shownName, onOpen = { onOpen(story) })
            }
        }
    }
}
