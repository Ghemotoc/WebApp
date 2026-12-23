/*
 * The arrow head every drop-down has (S1-E16-17b; drawn twice before).
 * Who calls it: MenuChip and PickField.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocSize

/** 14 dp, pointing down; decoration. */
@Composable
internal fun DownChevron(color: Color) {
    Canvas(Modifier.size(GhemotocSize.iconArrow)) {
        val line = GhemotocFixed.lineIcon.toPx()
        val tip = Offset(size.width / 2, size.height * 0.68f)
        drawLine(color, Offset(size.width * 0.1f, size.height * 0.32f), tip, line, StrokeCap.Round)
        drawLine(color, Offset(size.width * 0.9f, size.height * 0.32f), tip, line, StrokeCap.Round)
    }
}
