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
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.components.hasSideMenu
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.covers.CoverChoice
import tech.ghemotoc.ui.covers.StoryCover
import tech.ghemotoc.ui.covers.coversForRow
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.common__shelf__viewMore
import tech.ghemotoc.ui.resources.common__shelf__viewMoreHint
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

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
    BoxWithConstraints(modifier) {
        // A tablet shows whole covers only; a phone's half cover says that there is more.
        val showsWhole = hasSideMenu(windowSize())
        val gap = if (showsWhole) wholeCoverGap(maxWidth, GhemotocSize.coverShelf, GhemotocSpace.gridCovers) else GhemotocSpace.large
        LazyRow(contentPadding = PaddingValues(horizontal = edge), horizontalArrangement = Arrangement.spacedBy(gap)) {
            itemsIndexed(stories) { index, story ->
                CoverCard(story, covers[index], GhemotocSize.coverShelf, onOpen = { onOpen(story) })
            }
            if (viewMore != null) item(key = "view-more") { ViewMoreCard(viewMore) }
        }
    }
}

/**
 * The gap that lets whole covers fill a line from edge to edge.
 *
 * @param least the smallest gap; a line too short for two covers takes it.
 */
fun wholeCoverGap(room: Dp, cover: Dp, least: Dp): Dp {
    val count = ((room + least) / (cover + least)).toInt()
    return if (count < 2) least else (room - cover * count) / (count - 1)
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
            .width(GhemotocSize.coverShelf)
            .heightIn(min = GhemotocSize.coverShelf * COVER_HEIGHT)
            .clip(RoundedCornerShape(GhemotocRadii.cover))
            .background(colors.surfaceBox)
            .clickable(role = Role.Button, onClick = viewMore.open)
            .padding(GhemotocSpace.medium),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny, Alignment.CenterVertically),
    ) {
        Text(stringResource(Res.string.common__shelf__viewMore), style = GhemotocText.button, color = colors.link)
        Text(
            stringResource(Res.string.common__shelf__viewMoreHint, viewMore.total.toString(), viewMore.title),
            style = GhemotocText.meta,
            color = colors.meta,
        )
    }
}

/**
 * A cover that opens its story; the whole card is one button.
 *
 * The title and writer stand under it only when the cover doesn't draw its title, and with large
 * text, because the words on a cover can't grow (Sasha's rules, 23 Dec 2026).
 *
 * @param width the cover's width; its height follows.
 */
@Composable
internal fun CoverCard(story: StoryCardAnswer, cover: CoverChoice, width: Dp, onOpen: () -> Unit) {
    val hasWordsUnder = !cover.drawsTitle || hasLargeText()
    Column(
        Modifier.width(width).clickable(role = Role.Button, onClick = onOpen),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny),
    ) {
        // Said once: by the cover, or by the words under it.
        val spokenName = if (hasWordsUnder) null else metaLine(story.title, story.writer.shownName)
        StoryCover(story.title, story.writer.shownName, cover, width, spokenName = spokenName)
        if (hasWordsUnder) WordsUnderCover(story)
    }
}

/** The title and the writer. */
@Composable
private fun WordsUnderCover(story: StoryCardAnswer) {
    val colors = GhemotocTokens.colors
    Text(
        story.title,
        // The whole width, so that a title in Arabic or Hebrew starts at the right.
        Modifier.fillMaxWidth().padding(top = GhemotocSpace.tiny),
        style = GhemotocText.titleUnderCover.inLanguage(story.languageCode),
        color = colors.heading,
        // Cut text keeps its whole wording for screen readers.
        maxLines = 2,
        overflow = TextOverflow.Ellipsis,
    )
    Text(
        story.writer.shownName,
        style = GhemotocText.meta,
        color = colors.meta,
        maxLines = 1,
        overflow = TextOverflow.Ellipsis,
    )
}
