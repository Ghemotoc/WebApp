/*
 * One line of covers that scrolls sideways (APPS-HUB-1; DoD: a shelf is always one line, at most
 * 20 stories, with no scrollbar and no fading edge).
 * Who calls it: Home, and later Search, the story page and the writer pages.
 * What it calls next: StoryCover for each story.
 */
package tech.ghemotoc.ui.stories

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import tech.ghemotoc.ui.covers.CoverChoice
import tech.ghemotoc.ui.covers.StoryCover
import tech.ghemotoc.ui.covers.coversForRow
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The covers' one size in the apps (canvas, 13 Dec 2026). */
val SHELF_COVER_WIDTH: Dp = 112.dp

/**
 * A shelf of stories.
 *
 * @param stories in the shelf's order; the database sends at most 20.
 * @param edge the space before the first cover and after the last, the page's own margin.
 * @param onOpen opens a story's page.
 */
@Composable
fun StoryShelf(
    stories: List<StoryCardAnswer>,
    edge: Dp,
    onOpen: (StoryCardAnswer) -> Unit,
    modifier: Modifier = Modifier,
) {
    // Chosen together, so two neighbours never share a pattern.
    val covers = remember(stories) { coversForRow(stories.map { it.coverSource }) }
    LazyRow(
        modifier = modifier,
        contentPadding = PaddingValues(horizontal = edge),
        horizontalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        itemsIndexed(stories) { index, story ->
            ShelfCard(story, covers[index], onOpen = { onOpen(story) })
        }
    }
}

/** A cover with its title and writer under it; the whole card is one button. */
@Composable
private fun ShelfCard(story: StoryCardAnswer, cover: CoverChoice, onOpen: () -> Unit) {
    val colors = GhemotocTokens.colors
    Column(
        Modifier.width(SHELF_COVER_WIDTH).clickable(role = Role.Button, onClick = onOpen),
        verticalArrangement = Arrangement.spacedBy(4.dp),
    ) {
        // The title and writer stand under it as text, so the cover itself says nothing.
        StoryCover(story.title, story.writer.shownName, cover, SHELF_COVER_WIDTH, Modifier.padding(bottom = 4.dp))
        Text(
            story.title,
            style = MaterialTheme.typography.labelLarge.inLanguage(story.languageCode),
            color = colors.heading,
            // Cut text keeps its whole wording for screen readers.
            maxLines = 2,
            overflow = TextOverflow.Ellipsis,
        )
        Text(
            story.writer.shownName,
            style = MaterialTheme.typography.bodySmall,
            color = colors.meta,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
    }
}
