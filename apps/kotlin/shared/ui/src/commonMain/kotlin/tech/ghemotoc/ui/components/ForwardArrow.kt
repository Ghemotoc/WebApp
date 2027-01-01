/*
 * The arrow head that says a line opens something (APPS-HUB-1; its own file since S1-E16-17a).
 * Who calls it: SettingRow, SectionTitle and ListRow.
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
import androidx.compose.ui.unit.LayoutDirection
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The grid every line icon is drawn on. */
private const val GRID = 24f

/**
 * The arrow, pointing the way reading goes; decoration, so screen readers skip it.
 *
 * @param ink its color: quiet, unless it should be seen first.
 */
@Composable
internal fun ForwardArrow(ink: Color = GhemotocTokens.colors.meta) {
    Canvas(Modifier.size(GhemotocSize.icon)) {
        // The chevron stands at the end of its grid, so it ends on the page margin; it is turned round in a right-to-left language.
        fun across(x: Float) = (if (layoutDirection == LayoutDirection.Rtl) GRID - x else x) / GRID * size.width
        fun down(y: Float) = y / GRID * size.height
        val tip = Offset(across(21f), down(12f))
        val line = GhemotocFixed.lineIcon.toPx()
        drawLine(ink, Offset(across(15f), down(6f)), tip, line, StrokeCap.Round)
        drawLine(ink, Offset(across(15f), down(18f)), tip, line, StrokeCap.Round)
    }
}
