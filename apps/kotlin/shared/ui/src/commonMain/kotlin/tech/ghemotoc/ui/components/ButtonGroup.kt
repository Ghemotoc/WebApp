/*
 * The place of a page's buttons, so no screen decides how wide a button is (S1-E16-17b; the rules
 * file of 23 Dec 2026, "Two buttons sit side by side only when each fits").
 * Who calls it: every page and sheet with a button of its own.
 * What it calls next: buttonPlan for the widths, then the buttons it is given.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.unit.Constraints
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace

/**
 * One button in the middle of the page, 300 dp wide. Two stand side by side with the same width when
 * the words of each fit; otherwise, and with three or more, one stands under the other.
 *
 * @param isStacked true to keep them under each other also where they would fit, such as the
 *   Google and Apple buttons.
 * @param isBesideCover true beside a story's cover: the buttons start where the words do, and are
 *   only as wide as they need to be.
 * @param buttons the main button first, then the quiet ones.
 */
@Composable
fun ButtonGroup(
    modifier: Modifier = Modifier,
    isStacked: Boolean = false,
    isBesideCover: Boolean = false,
    buttons: @Composable () -> Unit,
) {
    // A button lower than a finger already has room around it; that room is part of the gap.
    val roomAround = (GhemotocSize.touch - GhemotocSize.button).coerceAtLeast(GhemotocSpace.none)
    val gapBetweenLines = GhemotocSpace.medium - roomAround
    val gapBeside = GhemotocSpace.medium
    val usualWidth = when {
        isBesideCover -> GhemotocSize.buttonBesideCover
        // Large text needs the whole width of a phone, like the fields above the buttons.
        hasLargeText() -> GhemotocSize.widestForm
        else -> GhemotocSize.buttonWidest
    }
    Layout(
        content = { CompositionLocalProvider(LocalIsInButtonGroup provides true, buttons) },
        modifier = modifier.fillMaxWidth(),
    ) { measurables, constraints ->
        // Step 1: how wide the buttons are, and whether two of them share the line.
        val wordWidths = measurables.map { it.maxIntrinsicWidth(Constraints.Infinity) }
        val plan = buttonPlan(wordWidths, constraints.maxWidth, usualWidth.roundToPx(), gapBeside.roundToPx(), isStacked)
        val placeables = measurables.map { it.measure(Constraints.fixedWidth(plan.width)) }
        // Step 2: the height of the one line, or of the lines and the gaps between them.
        val lineGap = gapBetweenLines.roundToPx()
        val height = if (plan.isSideBySide) {
            placeables.maxOf { it.height }
        } else {
            placeables.sumOf { it.height } + lineGap * (placeables.size - 1).coerceAtLeast(0)
        }
        // Step 3: put them in the middle, or under the words beside a cover.
        layout(constraints.maxWidth, height) {
            var x = if (isBesideCover) 0 else (constraints.maxWidth - plan.lineWidth) / 2
            var y = 0
            placeables.forEach { button ->
                button.placeRelative(x, y)
                if (plan.isSideBySide) x += plan.width + gapBeside.roundToPx() else y += button.height + lineGap
            }
        }
    }
}

/**
 * Where a group's buttons go, in pixels.
 *
 * @property width the width of each button.
 * @property lineWidth the width of the line that is centered.
 */
data class ButtonPlan(val width: Int, val lineWidth: Int, val isSideBySide: Boolean)

/**
 * Works out a group's widths.
 *
 * @param wordWidths how wide each button is with its words on one line.
 * @param room the width of the page.
 * @param usualWidth how wide a button is when there is room; only longer words make it wider.
 * @param gap between two buttons on one line.
 * @param isStacked never put two on one line.
 */
fun buttonPlan(wordWidths: List<Int>, room: Int, usualWidth: Int, gap: Int, isStacked: Boolean): ButtonPlan {
    val widest = wordWidths.maxOrNull() ?: 0
    // Step 1: two buttons share the line when each fits in its half.
    val half = minOf((room - gap) / 2, usualWidth)
    if (wordWidths.size == 2 && !isStacked && widest <= half) return ButtonPlan(half, lineWidth = 2 * half + gap, isSideBySide = true)
    // Step 2: otherwise each has the usual width, more for long words, never more than the page.
    val width = minOf(maxOf(usualWidth, widest), room)
    return ButtonPlan(width, lineWidth = width, isSideBySide = false)
}
