/*
 * A line of facts joined by middots, such as "Lia · 15 chapters · All ages" (S1-E16-18c; Sasha's
 * rules, "Largest text", 23 and 31 Dec 2026).
 * Who calls it: ListRow, the heads of the pages and every other place that shows metaLine().
 * What it calls next: factsOnOwnLines(), tested in FactsTextTest.
 *
 * Facts that fit stay on one line with their dots. Where they don't, each fact gets its own line and
 * the dots go (S1-E16-49). A screen reader reads the same sentence in both cases.
 */
package tech.ghemotoc.ui.components

import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.IntrinsicMeasurable
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.layout.MeasurePolicy
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.getTextLayoutResult
import androidx.compose.ui.semantics.text
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Constraints

/** What metaLine() puts between two facts. */
internal const val FACT_DOT = " · "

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

/**
 * The same for facts with a part that looks different, such as an underlined name. A link inside the
 * facts would not be found by a screen reader: a line with one stays a Text.
 */
@Composable
internal fun FactsText(
    facts: AnnotatedString,
    modifier: Modifier = Modifier,
    style: TextStyle,
    color: Color = Color.Unspecified,
    textAlign: TextAlign? = null,
    maxLines: Int = Int.MAX_VALUE,
) {
    // One fact wraps like any other words, and a line that must stay one line ends with "…".
    if (FACT_DOT !in facts || maxLines == 1) {
        Text(facts, modifier, color, style = style, textAlign = textAlign, maxLines = maxLines, overflow = TextOverflow.Ellipsis)
        return
    }
    val below = remember(facts) { factsOnOwnLines(facts) }
    val drawn = remember { DrawnFacts() }
    Layout(
        content = {
            listOf(facts, below).forEach { words ->
                Text(
                    words,
                    color = color,
                    style = style,
                    textAlign = textAlign,
                    maxLines = maxLines,
                    overflow = TextOverflow.Ellipsis,
                    onTextLayout = { drawn.layout = it },
                )
            }
        },
        // A screen reader hears the sentence with its dots, once, however the words are drawn.
        modifier = modifier.clearAndSetSemantics {
            text = facts
            getTextLayoutResult { layouts -> drawn.layout?.let(layouts::add) ?: false }
        },
        measurePolicy = OneLineOrBelowEachOther,
    )
}

/** How the words on the screen are laid out. @property layout null until they are measured. */
private class DrawnFacts(var layout: TextLayoutResult? = null)

/**
 * Draws the first of two texts where it fits on one line, else the second. It decides while the page
 * is measured, so a row never changes its height once it is on the screen.
 */
private val OneLineOrBelowEachOther = MeasurePolicy { texts, room ->
    val shown = if (texts[0].fitsIn(room)) texts[0] else texts[1]
    val words = shown.measure(room)
    layout(words.width, words.height) { words.place(0, 0) }
}

/** Whether the words need no more than the width of [room]. */
private fun IntrinsicMeasurable.fitsIn(room: Constraints): Boolean =
    !room.hasBoundedWidth || maxIntrinsicWidth(Constraints.Infinity) <= room.maxWidth

/** [facts] with a new line in place of each dot; its bold and underlined parts stay as they are. */
fun factsOnOwnLines(facts: AnnotatedString): AnnotatedString = buildAnnotatedString {
    var done = 0
    var dot = facts.indexOf(FACT_DOT)
    while (dot >= 0) {
        append(facts.subSequence(done, dot))
        append('\n')
        done = dot + FACT_DOT.length
        dot = facts.indexOf(FACT_DOT, done)
    }
    append(facts.subSequence(done, facts.length))
}
