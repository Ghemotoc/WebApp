/*
 * Draws a poem: every line where the writer broke it, indents and line numbers (APPS-HUB-3; board
 * B15, the website's LAYOUTS-3).
 * Who calls it: ReaderText.
 * What it calls next: RunsText, and ChapterPartView for everything else.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextIndent
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.em
import androidx.compose.ui.unit.sp
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.reading__poem__stanza
import tech.ghemotoc.ui.theme.GhemotocTokens

/** How far in each of the writer's indent steps goes. */
private const val INDENT_STEP = 1.2

/** How far in the rest of a line too long for the screen goes, so it doesn't look like a new line. */
private const val WRAPPED_INDENT = 1.4

/** The margin that holds "5", "10", "105". */
private val NumberMargin = 32.dp

/** One block of the poem. */
@Composable
fun PoemPartView(part: PoemPart, chapter: ChapterAnswer, look: TextLook) {
    val isCentred = chapter.poemAlignment == CENTRED
    when (part) {
        is PoemPart.Stanza -> StanzaView(part, look, isCentred, hasNumbers = chapter.showLineNumbers == true)
        is PoemPart.Other -> when (val other = part.part) {
            is ChapterPart.Heading -> PoemHeading(other, look, isCentred)
            else -> ChapterPartView(other, chapter, look)
        }
    }
}

/** The value of poem_alignment for a poem in the middle of the page. */
internal const val CENTRED = "centre"

/** A stanza, line by line, named by its number for screen readers. */
@Composable
private fun StanzaView(stanza: PoemPart.Stanza, look: TextLook, isCentred: Boolean, hasNumbers: Boolean) {
    val spokenName = stringResource(Res.string.reading__poem__stanza, stanza.number)
    Column(Modifier.fillMaxWidth().semantics { contentDescription = spokenName }) {
        stanza.lines.forEach { line ->
            Row(Modifier.fillMaxWidth()) {
                if (hasNumbers) LineNumber(line.shownNumber)
                RunsText(line.runs, look, Modifier.weight(1f), style = lineStyle(look.body, line, isCentred), joinsLines = false)
            }
        }
    }
}

/** The line's own indent, and a deeper one for what wraps onto the next row. */
private fun lineStyle(body: TextStyle, line: PoemLine, isCentred: Boolean): TextStyle {
    if (isCentred) return body.copy(textAlign = TextAlign.Center)
    val start = line.indentSteps * INDENT_STEP
    return body.copy(textIndent = TextIndent(firstLine = start.em, restLine = (start + WRAPPED_INDENT).em))
}

/** A number in the margin. Screen readers skip it: they would read it in the middle of a verse. */
@Composable
private fun LineNumber(number: Int?) {
    Text(
        number?.toString().orEmpty(),
        Modifier.width(NumberMargin).padding(end = 12.dp, top = 8.dp).clearAndSetSemantics { },
        style = MaterialTheme.typography.bodySmall.copy(fontSize = 12.sp),
        color = GhemotocTokens.colors.meta,
        textAlign = TextAlign.End,
    )
}

/** A poem's title inside a chapter of several poems. */
@Composable
private fun PoemHeading(heading: ChapterPart.Heading, look: TextLook, isCentred: Boolean) {
    RunsText(
        heading.runs,
        look,
        Modifier.fillMaxWidth().padding(top = 12.dp).semantics { heading() },
        style = look.scaled(POEM_TITLE_SIZE, FontWeight.SemiBold)
            .copy(textAlign = if (isCentred) TextAlign.Center else TextAlign.Start),
    )
}

/** The title's size beside the lines (22 for 20). */
private const val POEM_TITLE_SIZE = 1.1f
