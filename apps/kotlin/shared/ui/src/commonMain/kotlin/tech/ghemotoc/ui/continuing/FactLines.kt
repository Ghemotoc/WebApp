/*
 * A story's few facts on one line with dots between them, or each on its own line where they don't
 * fit, so that no line ends with a dot (S1-E16-48; Sasha, 31 Dec 2026).
 * Who calls it: ContinueBar on a phone and ContinueBox in a tablet's menu.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.continuing

import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.TextOverflow
import tech.ghemotoc.ui.stories.metaLine

/** The most lines one fact takes with large text on a narrow phone. */
private const val FACT_LINES = 2

/** The facts. */
@Composable
internal fun FactLines(facts: List<String>, style: TextStyle, color: Color) {
    BoxWithConstraints {
        val together = metaLine(*facts.toTypedArray())
        val fits = rememberTextMeasurer().measure(together, style, maxLines = 1).size.width <= constraints.maxWidth
        Column {
            (if (fits) listOf(together) else facts).forEach { line ->
                Text(line, style = style, color = color, maxLines = FACT_LINES, overflow = TextOverflow.Ellipsis)
            }
        }
    }
}
