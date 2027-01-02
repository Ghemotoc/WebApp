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
 * One button in the middle of the page, 300 dp wide or as wide as a phone's page. Two stand side by side with the same width when
 * the words of each fit; otherwise, and with three or more, one stands under the other. Beside a
 * cover also three share the line where they fit. Under the words of an empty list they always stand under
 * each other at the left, 240 wide, and 300 at the largest text (S1-E16-54). At the foot of an empty page they
 * are as wide as its words on a phone, and 320 on a tablet (S1-E16-80). In a short form and in a small window they
 * stand under each other, as wide as the fields and the words (S1-E16-81).
 *
 * @param isStacked true to keep them under each other also where they would fit, such as the
 *   Google and Apple buttons.
 * @param pairsFirst true for three buttons whose first two share a line, with the third under them as
 *   wide as that line: the story page's Start reading, Add to shelf and Download.
 * @param fillsColumn true on a page whose main button is as wide as the words under it: the story
 *   page's Start reading, from margin to margin on a phone (S1-E16-56).
 * @param isBesideCover true beside a story's cover: the buttons start where the words do, and are
 *   only as wide as they need to be.
 * @param buttons the main button first, then the quiet ones.
 */
@Composable
fun ButtonGroup(
    modifier: Modifier = Modifier,
    isStacked: Boolean = false,
    isBesideCover: Boolean = false,
    pairsFirst: Boolean = false,
    fillsColumn: Boolean = false,
    buttons: @Composable () -> Unit,
) {
    val place = LocalButtonPlace.current
    val isAlwaysStacked = place == ButtonPlace.UnderEmptyList || place == ButtonPlace.PageFoot || place == ButtonPlace.InColumn
    // A button lower than a finger already has room around it; that room is part of the gap.
    val height = if (place == ButtonPlace.PageFoot) GhemotocSize.buttonAtFoot else GhemotocSize.button
    val roomAround = (GhemotocSize.touch - height).coerceAtLeast(GhemotocSpace.none)
    val gapBetweenLines = GhemotocSpace.medium - roomAround
    val gapBeside = GhemotocSpace.medium
    val usualWidth = when {
        isBesideCover -> GhemotocSize.buttonBesideCover
        place == ButtonPlace.PageFoot -> GhemotocSize.buttonAtFootWidest
        place == ButtonPlace.UnderEmptyList -> if (hasLargeText()) GhemotocSize.buttonWidest else GhemotocSize.buttonInMessage
        // Large text needs the whole width of a phone, like the fields above the buttons.
        hasLargeText() || fillsColumn || place == ButtonPlace.InColumn -> GhemotocSize.widestForm
        else -> GhemotocSize.buttonWidest
    }
    Layout(
        content = { CompositionLocalProvider(LocalIsInButtonGroup provides true, buttons) },
        modifier = modifier.fillMaxWidth(),
    ) { measurables, constraints ->
        // Step 1: how wide the buttons are, and whether two of them share the line.
        val wordWidths = measurables.map { it.maxIntrinsicWidth(Constraints.Infinity) }
        val sharing = when {
            isStacked || isAlwaysStacked -> LineSharing.NEVER
            isBesideCover -> LineSharing.ALL
            pairsFirst -> LineSharing.FIRST_TWO
            else -> LineSharing.TWO
        }
        val plan = buttonPlan(wordWidths, constraints.maxWidth, usualWidth.roundToPx(), gapBeside.roundToPx(), sharing)
        val placeables = measurables.mapIndexed { place, button ->
            button.measure(Constraints.fixedWidth(if (place < plan.onFirstLine) plan.width else plan.lineWidth))
        }
        // Step 2: the height of the first line, and of the lines under it with the gaps between them.
        val lineGap = gapBetweenLines.roundToPx()
        val firstLine = placeables.take(plan.onFirstLine)
        val lower = placeables.drop(plan.onFirstLine)
        val firstHeight = firstLine.maxOfOrNull { it.height } ?: 0
        val height = firstHeight + lower.sumOf { it.height + lineGap }
        // Step 3: put them in the middle, or under the words beside a cover and on a page that starts at the left.
        layout(constraints.maxWidth, height) {
            val start = if (isBesideCover || place.startsLeft) 0 else (constraints.maxWidth - plan.lineWidth) / 2
            firstLine.forEachIndexed { place, button -> button.placeRelative(start + place * (plan.width + gapBeside.roundToPx()), 0) }
            var y = firstHeight
            lower.forEach { button ->
                y += lineGap
                button.placeRelative(start, y)
                y += button.height
            }
        }
    }
}

/** Which buttons of a group may stand side by side. */
enum class LineSharing {
    /** One under the other, always. */
    NEVER,

    /** Two that are alone in their group. */
    TWO,

    /** The first two, also with others under them. */
    FIRST_TWO,

    /** As many as there are. */
    ALL,
}

/**
 * Where a group's buttons go, in pixels.
 *
 * @property width the width of each button on the first line.
 * @property lineWidth the width of the line that is centered, and of each button under it.
 * @property onFirstLine how many buttons stand on the first line; each of the others has its own.
 */
data class ButtonPlan(val width: Int, val lineWidth: Int, val onFirstLine: Int)

/**
 * Works out a group's widths.
 *
 * @param wordWidths how wide each button is with its words on one line.
 * @param room the width of the page.
 * @param usualWidth how wide a button is when there is room; only longer words make it wider.
 * @param gap between two buttons on one line.
 * @param sharing which of them may share a line.
 */
fun buttonPlan(wordWidths: List<Int>, room: Int, usualWidth: Int, gap: Int, sharing: LineSharing): ButtonPlan {
    // Step 1: the buttons share the first line when each fits in its part of it.
    val wanted = when (sharing) {
        LineSharing.NEVER -> 1
        LineSharing.TWO -> if (wordWidths.size == 2) 2 else 1
        LineSharing.FIRST_TWO -> 2
        LineSharing.ALL -> wordWidths.size
    }
    // Where three don't fit beside a cover, two of them may.
    for (count in minOf(wanted, wordWidths.size) downTo 2) {
        val part = minOf((room - gap * (count - 1)) / count, usualWidth)
        if (wordWidths.take(count).all { it <= part }) {
            return ButtonPlan(part, lineWidth = count * part + gap * (count - 1), onFirstLine = count)
        }
    }
    // Step 2: otherwise each has the usual width, more for long words, never more than the page.
    val width = minOf(maxOf(usualWidth, wordWidths.maxOrNull() ?: 0), room)
    return ButtonPlan(width, lineWidth = width, onFirstLine = 1)
}
