/*
 * Draws a play: the name above each line, stage directions in italics, acts in the middle
 * (APPS-HUB-3; board B15, the website's LAYOUTS-2).
 * Who calls it: ReaderText.
 * What it calls next: RunsText, SoundView for an audio drama's sounds (S1-E16-90), and
 * ChapterPartView for everything else.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens

/** A name's size beside the line's words. */
private const val NAME_SIZE = 0.78f

/** The level of an act; a scene is one below. */
private const val ACT_LEVEL = 2
private const val ACT_SIZE = 1.1f

/** One block of the play. */
@Composable
fun PlayPartView(part: PlayPart, chapter: ChapterAnswer, look: TextLook, marks: TextMarks = NoMarks) {
    when (part) {
        is PlayPart.Speech -> SpeechView(part, look, marks)
        is PlayPart.Direction -> RunsText(
            part.runs,
            look,
            marks.modifier.fillMaxWidth(),
            style = look.body.copy(color = GhemotocTokens.colors.meta),
            marks = marks,
        )
        is PlayPart.Other -> when (val other = part.part) {
            is ChapterPart.Heading -> ActHeading(other, look)
            else -> OrdinaryPart(other, chapter, look, marks)
        }
    }
}

/** A line of sound or music in its box, and anything else as in prose. */
@Composable
private fun OrdinaryPart(part: ChapterPart, chapter: ChapterAnswer, look: TextLook, marks: TextMarks) {
    val sound = remember(part) { soundLine(part) }
    if (sound == null) ChapterPartView(part, chapter, look, marks) else SoundView(sound, look, marks)
}

/** The name and the line; a screen reader reads them together. */
@Composable
private fun SpeechView(speech: PlayPart.Speech, look: TextLook, marks: TextMarks) {
    Column(
        marks.modifier.fillMaxWidth().semantics(mergeDescendants = true) { },
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny),
    ) {
        Text(
            speech.name,
            style = look.scaled(NAME_SIZE, FontWeight.SemiBold).copy(
                fontFamily = GhemotocTokens.fonts.body,
                color = GhemotocTokens.colors.heading,
            ),
        )
        if (speech.line.isNotEmpty()) RunsText(speech.line, look, marks = marks)
    }
}

/** "Act one" and "Scene two", in the middle of the page. */
@Composable
private fun ActHeading(heading: ChapterPart.Heading, look: TextLook) {
    val size = if (heading.level == ACT_LEVEL) ACT_SIZE else 1f
    RunsText(
        heading.runs,
        look,
        Modifier.fillMaxWidth().padding(top = GhemotocSpace.medium).semantics { heading() },
        style = look.scaled(size, FontWeight.SemiBold).copy(textAlign = TextAlign.Center),
    )
}
