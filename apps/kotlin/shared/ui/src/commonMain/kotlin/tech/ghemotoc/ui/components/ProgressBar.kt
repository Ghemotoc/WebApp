/*
 * A thin bar that fills as the work goes on.
 * Who calls it: the file of a classic while it is made, and the writing month.
 * What it calls next: nothing. The words beside it say the same in numbers.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.ProgressBarRangeInfo
import androidx.compose.ui.semantics.progressBarRangeInfo
import androidx.compose.ui.semantics.semantics
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The bar. @param part how much is done, from 0 to 1. */
@Composable
internal fun ProgressBar(part: Float) {
    val colors = GhemotocTokens.colors
    Box(
        Modifier
            .fillMaxWidth()
            .semantics { progressBarRangeInfo = ProgressBarRangeInfo(part, 0f..1f) }
            .clip(RoundedCornerShape(GhemotocFixed.cornerProgress))
            .height(GhemotocFixed.progressLine)
            .background(colors.border),
    ) {
        Box(Modifier.fillMaxWidth(part).height(GhemotocFixed.progressLine).background(colors.plumFrom))
    }
}
