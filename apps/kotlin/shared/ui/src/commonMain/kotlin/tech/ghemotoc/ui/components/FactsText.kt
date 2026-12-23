/*
 * A line of facts joined by middots, such as "Lia · 15 chapters · All ages" (S1-E16-18c; Sasha's
 * rules, "Largest text", 23 Dec 2026).
 * Who calls it: ListRow, the heads of the pages and every other place that shows metaLine().
 * What it calls next: withoutDotsAtBreaks(), tested in FactsTextTest.
 *
 * Where the facts wrap, the dot between them goes, so no line starts or ends with one.
 */
package tech.ghemotoc.ui.components

import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow

/** What metaLine() puts between two facts. */
internal const val FACT_DOT = " · "

/** The facts without the dots where they wrapped. @property width the room they wrapped in. */
private class WrappedFacts(val width: Int, val words: AnnotatedString)

/** The facts, as metaLine() wrote them. */
@Composable
internal fun FactsText(
    facts: String,
    modifier: Modifier = Modifier,
    style: TextStyle,
    color: Color = Color.Unspecified,
    textAlign: TextAlign? = null,
    maxLines: Int = Int.MAX_VALUE,
) = FactsText(remember(facts) { AnnotatedString(facts) }, modifier, style, color, textAlign, maxLines)

/** The same for facts with a part that looks different, such as an underlined name. */
@Composable
internal fun FactsText(
    facts: AnnotatedString,
    modifier: Modifier = Modifier,
    style: TextStyle,
    color: Color = Color.Unspecified,
    textAlign: TextAlign? = null,
    maxLines: Int = Int.MAX_VALUE,
) {
    // Step 1: the facts are laid out as they are, which shows where they wrap.
    var wrapped by remember(facts, style) { mutableStateOf<WrappedFacts?>(null) }
    Text(
        wrapped?.words ?: facts,
        modifier,
        style = style,
        color = color,
        textAlign = textAlign,
        maxLines = maxLines,
        overflow = TextOverflow.Ellipsis,
        onTextLayout = { layout ->
            // Step 2: a dot at a break becomes the break itself, so every line keeps its words.
            val width = layout.layoutInput.constraints.maxWidth
            if (wrapped == null) {
                val words = withoutDotsAtBreaks(facts, layout.lineStarts())
                if (words != facts) wrapped = WrappedFacts(width, words)
            } else if (wrapped?.width != width) {
                // Step 3: another width wraps elsewhere, so it starts again from the facts.
                wrapped = null
            }
        },
    )
}

/** Where every line after the first begins. */
private fun TextLayoutResult.lineStarts(): List<Int> = (1 until lineCount).map { getLineStart(it) }

/**
 * [facts] with a new line in place of each dot that stands at a break.
 *
 * @param lineStarts where the lines after the first begin.
 */
fun withoutDotsAtBreaks(facts: AnnotatedString, lineStarts: List<Int>): AnnotatedString = buildAnnotatedString {
    var done = 0
    var dot = facts.indexOf(FACT_DOT)
    while (dot >= 0) {
        val end = dot + FACT_DOT.length
        // The break is before the dot, or after it: both would leave a dot at the edge of a line.
        if (lineStarts.any { it in dot + 1..end }) {
            append(facts.subSequence(done, dot))
            append('\n')
            done = end
        }
        dot = facts.indexOf(FACT_DOT, end)
    }
    append(facts.subSequence(done, facts.length))
}
