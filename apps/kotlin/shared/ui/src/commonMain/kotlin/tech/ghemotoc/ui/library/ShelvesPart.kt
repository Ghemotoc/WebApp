/*
 * The member's bookshelves, each a coloured band of covers (APPS-LIB-1; boards C01 and C08).
 * Who calls it: LibraryScreen.
 * What it calls next: the shelf and story routes, and the New shelf sheet.
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyListScope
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
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.SectionHeading
import tech.ghemotoc.ui.covers.StoryCover
import tech.ghemotoc.ui.covers.coversForRow
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__onlyYouSeeThem
import tech.ghemotoc.ui.resources.appLibrary__shelfCount
import tech.ghemotoc.ui.resources.library__lists__count
import tech.ghemotoc.ui.resources.library__lists__page__emptyTitle
import tech.ghemotoc.ui.resources.library__lists__seenBy__public
import tech.ghemotoc.ui.resources.library__start__body
import tech.ghemotoc.ui.resources.library__start__heading
import tech.ghemotoc.ui.resources.library__start__makeBookshelf
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.stories.ForwardArrow
import tech.ghemotoc.ui.stories.SHELF_COVER_WIDTH
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The shelves, or how to begin. */
internal fun LazyListScope.shelvesPart(shelves: List<ShelfAnswer>, actions: LibraryActions) {
    if (shelves.isEmpty()) {
        item(key = "no-shelves") { PageSection(top = 24) { NoShelves(actions.makeShelf) } }
        return
    }
    item(key = "shelf-count") {
        PageSection(top = 8) { MetaText(shelvesLine(shelves)) }
    }
    itemsIndexed(shelves, key = { _, shelf -> shelf.id }) { index, shelf ->
        PageSection(top = if (index == 0) 8 else 20) { ShelfBand(shelf, bandColor(index), actions.open) }
    }
}

/** "3 shelves · Only you can see them"; the second half only while it is true of each of them. */
@Composable
private fun shelvesLine(shelves: List<ShelfAnswer>): String = metaLine(
    pluralStringResource(Res.plurals.appLibrary__shelfCount, shelves.size, shelves.size),
    if (shelves.none { it.isPublic }) stringResource(Res.string.appLibrary__onlyYouSeeThem) else null,
)

/** No shelf yet: what one is for, and the button that makes it. */
@Composable
private fun NoShelves(onMake: () -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
        SectionHeading(stringResource(Res.string.library__start__heading))
        PageText(stringResource(Res.string.library__start__body))
        MainButton(stringResource(Res.string.library__start__makeBookshelf), onMake)
    }
}

/** Lilac, sky and yellow in turn, as on the board. */
@Composable
private fun bandColor(index: Int): Color {
    val colors = GhemotocTokens.colors
    val bands = listOf(colors.cardLilac, colors.cardSky, colors.cardYellow)
    return bands[index % bands.size]
}

/** One shelf: its name, which opens it, and its latest covers on a band. */
@Composable
private fun ShelfBand(shelf: ShelfAnswer, color: Color, open: (AppRoute) -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Row(
            Modifier
                .fillMaxWidth()
                .clickable(role = Role.Button) { open(AppRoute.Shelf(shelf.id)) }
                .heightIn(min = 48.dp),
            horizontalArrangement = Arrangement.spacedBy(12.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Column(Modifier.weight(1f)) {
                Text(
                    shelf.name,
                    modifier = Modifier.semantics { heading() },
                    style = MaterialTheme.typography.titleLarge,
                    color = GhemotocTokens.colors.heading,
                )
                MetaText(shelfFacts(shelf))
            }
            ForwardArrow()
        }
        if (shelf.covers.isEmpty()) EmptyBand(color) else CoverBand(shelf.covers, color, open)
    }
}

/** "6 stories", and "Anyone with the link" on a public shelf. */
@Composable
internal fun shelfFacts(shelf: ShelfAnswer): String = metaLine(
    pluralStringResource(Res.plurals.library__lists__count, shelf.storyCount, shelf.storyCount),
    if (shelf.isPublic) stringResource(Res.string.library__lists__seenBy__public) else null,
)

/** The covers, scrolling sideways inside the band. */
@Composable
private fun CoverBand(stories: List<StoryCardAnswer>, color: Color, open: (AppRoute) -> Unit) {
    // Chosen together, so two neighbours never share a pattern.
    val covers = remember(stories) { coversForRow(stories.map { it.coverSource }) }
    LazyRow(
        Modifier.fillMaxWidth().clip(RoundedCornerShape(GhemotocRadii.card)).background(color),
        contentPadding = PaddingValues(12.dp),
        horizontalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        itemsIndexed(stories, key = { _, story -> story.id }) { index, story ->
            Box(Modifier.clickable(role = Role.Button) { open(AppRoute.Story(story.slug)) }) {
                StoryCover(
                    story.title,
                    story.writer.shownName,
                    covers[index],
                    SHELF_COVER_WIDTH,
                    spokenName = spokenCover(story),
                )
            }
        }
    }
}

/** What a screen reader says for a cover that stands alone: its title and writer. */
internal fun spokenCover(story: StoryCardAnswer): String = "${story.title}, ${story.writer.shownName}"

/** The band of a shelf with nothing on it. */
@Composable
private fun EmptyBand(color: Color) {
    Text(
        stringResource(Res.string.library__lists__page__emptyTitle),
        Modifier
            .fillMaxWidth()
            .background(color, RoundedCornerShape(GhemotocRadii.card))
            .padding(horizontal = 16.dp, vertical = 24.dp),
        style = MaterialTheme.typography.bodyMedium,
        color = GhemotocTokens.colors.onCard,
    )
}
