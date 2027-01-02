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
import androidx.compose.ui.unit.em
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.reading__poem__stanza
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** How far in each of the writer's indent steps goes. */
private const val INDENT_STEP = 1.2

/** How far in the rest of a line too long for the screen goes, so it doesn't look like a new line. */
private const val WRAPPED_INDENT = 1.4

/** One block of the poem. */
@Composable
fun PoemPartView(part: PoemPart, chapter: ChapterAnswer, look: TextLook, marks: TextMarks = NoMarks) {
    val isCentred = chapter.poemAlignment == CENTRED
    when (part) {
        is PoemPart.Stanza -> StanzaView(part, StanzaLook(look, isCentred, hasNumbers = chapter.showLineNumbers == true), marks)
        is PoemPart.Other -> when (val other = part.part) {
            is ChapterPart.Heading -> PoemHeading(other, look, isCentred)
            else -> ChapterPartView(other, chapter, look)
        }
    }
}

/** The value of poem_alignment for a poem in the middle of the page. */
internal const val CENTRED = "centre"

/** How a poem's stanzas look. */
private class StanzaLook(val text: TextLook, val isCentred: Boolean, val hasNumbers: Boolean)

/** A stanza, line by line, named for screen readers by its number or, in a song, by its part. */
@Composable
private fun StanzaView(stanza: PoemPart.Stanza, look: StanzaLook, marks: TextMarks) {
    val spokenName = stanza.name ?: stringResource(Res.string.reading__poem__stanza, stanza.number)
    Column(marks.modifier.fillMaxWidth().semantics { contentDescription = spokenName }) {
        if (stanza.name != null) SongPartName(stanza.name, look)
        stanza.lines.forEachIndexed { index, line ->
            Row(Modifier.fillMaxWidth()) {
                if (look.hasNumbers) LineNumber(line.shownNumber)
                RunsText(
                    line.runs,
                    look.text,
                    Modifier.weight(1f),
                    style = lineStyle(look.text.body, line, look.isCentred),
                    joinsLines = false,
                    marks = marks,
                    line = index,
                )
            }
        }
    }
}

/** "Chorus", small over its lines. The stanza already has it as its name, so it is read once. */
@Composable
private fun SongPartName(name: String, look: StanzaLook) {
    Text(
        name,
        Modifier.fillMaxWidth()
            .padding(start = if (look.hasNumbers) GhemotocSize.lineNumbers else GhemotocSpace.none, bottom = GhemotocSpace.tiny)
            .clearAndSetSemantics { },
        style = look.text.scaled(PART_NAME_SIZE, FontWeight.SemiBold).copy(
            fontFamily = GhemotocTokens.fonts.body,
            color = GhemotocTokens.colors.meta,
            textAlign = if (look.isCentred) TextAlign.Center else TextAlign.Start,
        ),
    )
}

/** The name of a song's part beside its lines. */
private const val PART_NAME_SIZE = 0.78f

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
        Modifier.width(GhemotocSize.lineNumbers).padding(end = GhemotocSpace.medium, top = GhemotocSpace.small).clearAndSetSemantics { },
        style = GhemotocText.lineNumber,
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
        Modifier.fillMaxWidth().padding(top = GhemotocSpace.medium).semantics { heading() },
        style = look.scaled(POEM_TITLE_SIZE, FontWeight.SemiBold)
            .copy(textAlign = if (isCentred) TextAlign.Center else TextAlign.Start),
    )
}

/** The title's size beside the lines (22 for 20). */
private const val POEM_TITLE_SIZE = 1.1f
