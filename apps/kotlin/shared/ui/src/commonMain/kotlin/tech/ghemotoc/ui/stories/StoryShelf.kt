/*
 * One line of covers that scrolls sideways (APPS-HUB-1; DoD: a shelf is always one line, at most
 * 20 stories, with no scrollbar and no fading edge).
 * Who calls it: Home, Browse and Classics, and later the writer pages; StoryGrid for its cards.
 * What it calls next: StoryCover for each story.
 */
package tech.ghemotoc.ui.stories

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.covers.CoverChoice
import tech.ghemotoc.ui.covers.StoryCover
import tech.ghemotoc.ui.covers.coversForRow
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.common__shelf__viewMore
import tech.ghemotoc.ui.resources.common__shelf__viewMoreHint
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The covers' one size in the apps (canvas, 13 Dec 2026). */
val SHELF_COVER_WIDTH: Dp = 112.dp

/** A cover is half as tall again as it is wide. */
private const val COVER_HEIGHT = 1.5f

/**
 * A shelf of stories.
 *
 * @param stories in the shelf's order; the database sends at most 20.
 * @param edge the space before the first cover and after the last, the page's own margin.
 * @param onOpen opens a story's page.
 * @param viewMore the way to the whole list, or null when the shelf holds all of it.
 */
@Composable
fun StoryShelf(
    stories: List<StoryCardAnswer>,
    edge: Dp,
    onOpen: (StoryCardAnswer) -> Unit,
    modifier: Modifier = Modifier,
    viewMore: ViewMore? = null,
) {
    // Chosen together, so two neighbours never share a pattern.
    val covers = remember(stories) { coversForRow(stories.map { it.coverSource }) }
    LazyRow(
        modifier = modifier,
        contentPadding = PaddingValues(horizontal = edge),
        horizontalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        itemsIndexed(stories) { index, story ->
            CoverCard(story, covers[index], SHELF_COVER_WIDTH, onOpen = { onOpen(story) })
        }
        if (viewMore != null) item(key = "view-more") { ViewMoreCard(viewMore) }
    }
}

/**
 * The way from a shelf to its whole list.
 *
 * @property title the list's name.
 * @property total how many it holds.
 */
class ViewMore(val title: String, val total: Int, val open: () -> Unit)

/** The last place of a shelf: "View more", "54 in Trending" (DoD, shelves). */
@Composable
private fun ViewMoreCard(viewMore: ViewMore) {
    val colors = GhemotocTokens.colors
    Column(
        Modifier
            .width(SHELF_COVER_WIDTH)
            .heightIn(min = SHELF_COVER_WIDTH * COVER_HEIGHT)
            .clip(RoundedCornerShape(GhemotocRadii.cover))
            .background(colors.surfaceBox)
            .clickable(role = Role.Button, onClick = viewMore.open)
            .padding(12.dp),
        verticalArrangement = Arrangement.spacedBy(4.dp, Alignment.CenterVertically),
    ) {
        Text(stringResource(Res.string.common__shelf__viewMore), style = MaterialTheme.typography.labelLarge, color = colors.link)
        Text(
            stringResource(Res.string.common__shelf__viewMoreHint, viewMore.total.toString(), viewMore.title),
            style = MaterialTheme.typography.bodySmall,
            color = colors.meta,
        )
    }
}

/**
 * A cover with its title and writer under it; the whole card is one button.
 *
 * @param width the cover's width; its height follows.
 */
@Composable
internal fun CoverCard(story: StoryCardAnswer, cover: CoverChoice, width: Dp, onOpen: () -> Unit) {
    val colors = GhemotocTokens.colors
    Column(
        Modifier.width(width).clickable(role = Role.Button, onClick = onOpen),
        verticalArrangement = Arrangement.spacedBy(4.dp),
    ) {
        // The title and writer stand under it as text, so the cover itself says nothing.
        StoryCover(story.title, story.writer.shownName, cover, width, Modifier.padding(bottom = 4.dp))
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
