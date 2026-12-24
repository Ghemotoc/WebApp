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
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.Dp
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The box.
 *
 * @param color its colour: the quiet box unless the content has one of its own.
 * @param gap the space between the things in it, a name from GhemotocSpace.
 */
@Composable
fun ContentCard(
    modifier: Modifier = Modifier,
    color: Color = GhemotocTokens.colors.surfaceBox,
    gap: Dp = GhemotocSpace.small,
    content: @Composable ColumnScope.() -> Unit,
) {
    Column(
        modifier
            .fillMaxWidth()
            .background(color, RoundedCornerShape(GhemotocRadii.card))
            .padding(GhemotocSpace.cardInside),
        verticalArrangement = Arrangement.spacedBy(gap),
        content = content,
    )
}
