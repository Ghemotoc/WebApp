/*
 * A bar whose title stands in the middle of the screen (S1-E16-19; design rules for the app sizes,
 * approved by Robert, 23 Dec 2026).
 * Who calls it: ScreenTopBar and PageTitle, on a phone. A tablet keeps its title at the start until
 * its own frame is built (S1-E16-18g).
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.unit.Constraints
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace

/**
 * Where the title starts, from the bar's start edge.
 * It is centered on the screen. If it would touch a button there, it is centered in the room
 * between the buttons.
 *
 * @param bar the bar's width.
 * @param start how much the buttons before the title take.
 * @param end how much the buttons after it take.
 * @param title the title's width, never more than the room between them.
 */
fun centeredTitleStart(bar: Int, start: Int, end: Int, title: Int): Int {
    val inTheMiddle = (bar - title) / 2
    val touchesAButton = inTheMiddle < start || inTheMiddle + title > bar - end
    return if (touchesAButton) start + (bar - start - end - title) / 2 else inTheMiddle
}

/**
 * The bar.
 *
 * @param start the buttons before the title, such as Back.
 * @param end the buttons after it.
 * @param title the title; it gets the room between the buttons and shortens itself to fit.
 */
@Composable
internal fun CenteredBar(
    modifier: Modifier = Modifier,
    start: @Composable RowScope.() -> Unit = {},
    end: @Composable RowScope.() -> Unit = {},
    title: @Composable () -> Unit,
) {
    // Where a side has no button, a long title still ends at the page's own margin.
    val margin = GhemotocSpace.pageMargin - GhemotocSpace.tiny
    Layout(
        contents = listOf(
            { Row(verticalAlignment = Alignment.CenterVertically, content = start) },
            { Row(verticalAlignment = Alignment.CenterVertically, content = end) },
            title,
        ),
        modifier = modifier.fillMaxWidth().padding(horizontal = GhemotocSpace.tiny).heightIn(min = GhemotocSize.bar),
    ) { (startParts, endParts, titleParts), room ->
        // Step 1: the buttons take what they need; the title gets the rest.
        val loose = Constraints(maxWidth = room.maxWidth, maxHeight = room.maxHeight)
        val before = startParts.single().measure(loose)
        val after = endParts.single().measure(loose)
        val startTaken = maxOf(before.width, margin.roundToPx())
        val endTaken = maxOf(after.width, margin.roundToPx())
        val left = (room.maxWidth - startTaken - endTaken).coerceAtLeast(0)
        val words = titleParts.firstOrNull()?.measure(loose.copy(maxWidth = left))
        // Step 2: the bar is as tall as its tallest part, so large text is never cut at the foot.
        val height = maxOf(before.height, after.height, words?.height ?: 0, room.minHeight)
        layout(room.maxWidth, height) {
            before.placeRelative(0, (height - before.height) / 2)
            after.placeRelative(room.maxWidth - after.width, (height - after.height) / 2)
            if (words != null) {
                val x = centeredTitleStart(room.maxWidth, startTaken, endTaken, words.width)
                words.placeRelative(x, (height - words.height) / 2)
            }
        }
    }
}
