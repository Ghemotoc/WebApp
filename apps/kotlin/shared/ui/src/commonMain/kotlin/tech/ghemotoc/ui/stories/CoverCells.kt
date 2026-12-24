/*
 * The columns of a grid of covers (S1-E16-17a; Sasha's rules of 23 Dec 2026): the first cover
 * starts on the page's margin and the last one ends on it, with the room that is left between them.
 * Who calls it: the lists of stories and a bookshelf's page.
 * What it calls next: nothing. Give the grid Arrangement.SpaceBetween, which spreads that room.
 */
package tech.ghemotoc.ui.stories

import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp

/** A phone always has three covers in a line; on a narrow one they are a little smaller. */
private const val FEWEST_COVERS = 3

/**
 * How many covers stand in a line, and how wide each is.
 *
 * @param room the line's width.
 * @param cover the width a cover has when there is room.
 * @param gap the least room between two covers.
 */
fun coversInLine(room: Int, cover: Int, gap: Int): List<Int> {
    val count = ((room + gap) / (cover + gap)).coerceAtLeast(FEWEST_COVERS)
    val widest = (room - gap * (count - 1)) / count
    return List(count) { minOf(cover, widest).coerceAtLeast(1) }
}

/** As many covers of [cover] as fit, at least [gap] apart. */
internal data class CoverCells(private val cover: Dp, private val gap: Dp) : GridCells {
    override fun Density.calculateCrossAxisCellSizes(availableSize: Int, spacing: Int): List<Int> =
        coversInLine(availableSize, cover.roundToPx(), gap.roundToPx())
}
