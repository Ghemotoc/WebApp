/*
 * Dragging a row of a recipe or a how-to by its handle (S1-E16-44; the handles on boards D26 and D27).
 * Who calls it: MovableRows.
 * What it calls next: the page, which swaps two rows each time the finger has passed half of one.
 *
 * Nobody needs to drag: every row also has Move up and Move down in its menu (WCAG 2.2, 2.5.7).
 */
package tech.ghemotoc.ui.recipes

import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import kotlin.math.abs

/**
 * One list's drag. All lengths are in pixels.
 *
 * @param onSwap moves the row at an index up (-1) or down (1).
 */
@Stable
class RowDrag(private val onSwap: (index: Int, by: Int) -> Unit) {
    /** The index of the row under the finger, or null. */
    var row: Int? by mutableStateOf(null)
        private set

    /** How far the row stands from its place. */
    var distance: Float by mutableFloatStateOf(0f)
        private set

    private val heights = mutableMapOf<Int, Int>()

    /** The row at [index] was laid out. */
    fun measured(index: Int, height: Int) {
        heights[index] = height
    }

    fun start(index: Int) {
        row = index
        distance = 0f
    }

    /** The finger went [by] further in a list of [count] rows. */
    fun move(by: Float, count: Int) {
        var index = row ?: return
        distance += by
        while (true) {
            val step = if (distance > 0) 1 else -1
            val next = index + step
            val height = heights[next].takeIf { next in 0..<count } ?: break
            if (abs(distance) <= height / 2f) break
            onSwap(index, step)
            // The two rows changed places, and so did their heights; the finger stays on the same row.
            heights[next] = heights[index] ?: height
            heights[index] = height
            distance -= step * height
            index = next
        }
        row = index
    }

    fun end() {
        row = null
        distance = 0f
    }
}
