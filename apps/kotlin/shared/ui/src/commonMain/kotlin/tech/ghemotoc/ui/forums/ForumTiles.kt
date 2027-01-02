/*
 * The tiles in front of forums and spaces (S1-E16-74; the website's ForumIconTile and SpaceTile; boards
 * F01, F01b and F06). A forum shows its icon on a plain box color. A space shows its logo, or its icon
 * on its banner color. Both are decoration, since the name stands beside them, so a screen reader
 * skips them.
 * Who calls it: TogetherScreen, ForumScreen, SpacesScreen and the search, through SettingRow and ListRow.
 * What it calls next: ForumLooks (the generated icons and colors) and the picture repository for a logo.
 */
package tech.ghemotoc.ui.forums

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.unit.Dp
import tech.ghemotoc.core.api.PictureStateAnswer
import tech.ghemotoc.data.PictureView
import tech.ghemotoc.ui.components.AppIcon
import tech.ghemotoc.ui.components.LeadingTile
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.pictures.LoadedPicture
import tech.ghemotoc.ui.pictures.PictureAnswer
import tech.ghemotoc.ui.pictures.rememberPictureAnswer
import tech.ghemotoc.ui.spaces.SpaceAnswer
import tech.ghemotoc.ui.theme.ForumLooks
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The level of a forum in the list: 0 is a category, 2 a subforum. Only this one has an icon. */
internal const val FORUM_LEVEL = 1

/** The tile and its icon, larger on a tablet and at the largest text (board F01). */
private class TileSize(val tile: Dp, val icon: Dp)

@Composable
private fun tileSize(): TileSize = if (hasLargeText()) {
    TileSize(GhemotocSize.forumTileLarge, GhemotocSize.forumTileIconLarge)
} else {
    TileSize(GhemotocSize.forumTile, GhemotocSize.forumTileIcon)
}

/** A forum's tile: its icon in the heading color on the box color. */
@Composable
internal fun forumTile(icon: String?): LeadingTile {
    val size = tileSize()
    val surface = GhemotocTokens.colors.surface
    val ink = GhemotocTokens.colors.heading
    return leading(size) { IconTile(icon, size, surface, ink) }
}

/** The room of a tile, for a subforum that stands among forums with one. */
@Composable
internal fun emptyTile(): LeadingTile {
    val size = tileSize()
    return leading(size) { Box(Modifier.size(size.tile)) }
}

/** A space's tile: its logo once it passed its check, and until then its icon on its banner color. */
@Composable
internal fun spaceTile(space: SpaceAnswer): LeadingTile {
    val size = tileSize()
    val banner = ForumLooks.banner(space.banner)
    val edge = GhemotocTokens.colors.border
    return leading(size) {
        val frame = Modifier.clip(RoundedCornerShape(GhemotocRadii.field))
            .border(GhemotocFixed.line, edge, RoundedCornerShape(GhemotocRadii.field))
        Box(frame.size(size.tile)) {
            IconTile(space.icon, size, banner.color, banner.content)
            space.logoPicture?.let { SpaceLogo(it) }
        }
    }
}

/** 16 between the tile and the words: the row's own 12 and 4 more. */
@Composable
private fun leading(size: TileSize, draw: @Composable () -> Unit): LeadingTile {
    val gap = GhemotocSpace.tiny
    return LeadingTile(lineStart = size.tile + GhemotocSpace.large) { Box(Modifier.padding(end = gap)) { draw() } }
}

@Composable
private fun IconTile(icon: String?, size: TileSize, background: Color, ink: Color) {
    Box(
        Modifier.size(size.tile).clip(RoundedCornerShape(GhemotocRadii.field)).background(background),
        contentAlignment = Alignment.Center,
    ) {
        AppIcon(ForumLooks.icon(icon), spokenName = null, size = size.icon, tint = ink)
    }
}

/** The logo over the icon. While it is checked, removed or can't be downloaded, the icon stays. */
@Composable
private fun SpaceLogo(logo: PictureStateAnswer) {
    val pictures = LocalGhemotocBackend.current.pictures
    var hasFailed by remember(logo) { mutableStateOf(false) }
    val answer = rememberPictureAnswer(logo) { pictures.view(logo) }
    val shown = (answer as? PictureAnswer.Known)?.view as? PictureView.Shown
    if (shown == null || hasFailed) return
    LoadedPicture(
        picture = shown,
        description = null,
        contentScale = ContentScale.Crop,
        onLoaded = {},
        onFailed = { hasFailed = true },
        modifier = Modifier.fillMaxSize(),
    )
}
