/*
 * A flat box on a page, for a note or a few facts that belong together (S1-E16-17c; ContentCard on
 * the design boards). No edge and no shadow.
 * Who calls it: the reading days, the safety contacts, the note on Classics and the closed account.
 * What it calls next: nothing; the screen passes what it holds.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Dp
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The box.
 *
 * @param color its colour: the quiet box unless the content has one of its own.
 * @param gap the space between the things in it, a name from GhemotocSpace.
 * @param endsInLink true when the last thing is a LinkButton. Its touch area is taller than its words, so the
 *   box gives that much less room under it: the words then stand as far from the edge as the first line.
 */
@Composable
fun ContentCard(
    modifier: Modifier = Modifier,
    color: Color = GhemotocTokens.colors.surfaceBox,
    gap: Dp = GhemotocSpace.small,
    endsInLink: Boolean = false,
    content: @Composable ColumnScope.() -> Unit,
) {
    Column(
        modifier
            .fillMaxWidth()
            .background(color, RoundedCornerShape(GhemotocRadii.card))
            .padding(GhemotocSpace.cardInside.let { PaddingValues(it, it, it, if (endsInLink) it - roomUnderLink() else it) }),
        verticalArrangement = Arrangement.spacedBy(gap),
        content = content,
    )
}

/** The empty room under the words of a LinkButton; none once large text fills its touch area. */
@Composable
private fun roomUnderLink(): Dp {
    val words = with(LocalDensity.current) { GhemotocText.buttonSmall.lineHeight.toDp() }
    return ((GhemotocSize.touch - minOf(words, GhemotocSize.touch)) / 2).coerceAtMost(GhemotocSpace.cardInside)
}
