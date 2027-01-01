/*
 * The thin bar under the facts of a story to go on with: how much of the chapter is read (S1-E16-55;
 * Robert, 1 January 2027: "with this progress bar from option 2").
 * Who calls it: ContinueReadingCard on Home and ContinueBox in a tablet's menu. The bar over a phone's
 * tabs has none, because its words say it.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.unit.LayoutDirection
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens

private const val WHOLE = 100f

/**
 * The bar, as wide as what it stands in. Screen readers skip it: the words beside it say the same.
 *
 * @param percent how much of the chapter is read, 0 to 100, or null when it isn't started.
 */
@Composable
internal fun ReadingBar(percent: Int?, modifier: Modifier = Modifier) {
    val line = GhemotocTokens.colors.border
    val ink = GhemotocTokens.colors.heading
    val share = (percent ?: 0).coerceIn(0, WHOLE.toInt()) / WHOLE
    Spacer(
        modifier.padding(top = GhemotocSpace.aboveReadingBar).fillMaxWidth().height(GhemotocSize.readingBar).drawBehind {
            drawRoundLine(line, size.width)
            // A chapter that was only just begun still shows a whole round dot.
            if (share > 0f) drawRoundLine(ink, maxOf(size.width * share, size.height))
        },
    )
}

/** A line with round ends from the side where reading starts. */
private fun DrawScope.drawRoundLine(color: Color, width: Float) {
    val left = if (layoutDirection == LayoutDirection.Rtl) size.width - width else 0f
    drawRoundRect(color, Offset(left, 0f), Size(width, size.height), CornerRadius(size.height / 2))
}
