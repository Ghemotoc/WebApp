/*
 * The four kinds of writing as coloured tiles, two a line (APPS-HUB-5; boards A04 and A07).
 * Who calls it: Search's first page and Browse.
 * What it calls next: whatever the screen passes as onOpen, with the category's name in the database.
 */
package tech.ghemotoc.ui.browse

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.Role
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.story.categoryName
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** From this text size "Non-fiction" is wider than half a phone. */
private const val LARGE_TEXT = 1.3f

/** The tiles, in the boards' order. */
@Composable
internal fun KindTiles(onOpen: (categorySlug: String) -> Unit) {
    val colors = GhemotocTokens.colors
    val tiles = listOf(
        "fiction" to colors.cardSky,
        "poetry" to colors.cardPink,
        "plays" to colors.cardYellow,
        "nonfiction_essays" to colors.cardLilac,
    )
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        // Very large text gets a line for each tile, so no name breaks inside a word.
        val tilesALine = if (LocalDensity.current.fontScale > LARGE_TEXT) 1 else 2
        tiles.chunked(tilesALine).forEach { pair ->
            // Both tiles of a line grow together when large text makes one taller.
            Row(Modifier.height(IntrinsicSize.Max), horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
                pair.forEach { (slug, colour) ->
                    KindTile(slug, colour, Modifier.weight(1f).fillMaxHeight(), onOpen = { onOpen(slug) })
                }
            }
        }
    }
}

/** One tile; the whole of it is one button. */
@Composable
private fun KindTile(categorySlug: String, colour: Color, modifier: Modifier, onOpen: () -> Unit) {
    Box(
        modifier
            .heightIn(min = GhemotocSize.tile)
            .clip(RoundedCornerShape(GhemotocRadii.card))
            .background(colour)
            .clickable(role = Role.Button, onClick = onOpen)
            .padding(horizontal = GhemotocSpace.pageMargin, vertical = GhemotocSpace.medium),
        contentAlignment = Alignment.BottomStart,
    ) {
        Text(
            categoryName(categorySlug)?.let { stringResource(it) } ?: categorySlug,
            style = GhemotocText.titleTile,
            color = GhemotocTokens.colors.onCard,
        )
    }
}
