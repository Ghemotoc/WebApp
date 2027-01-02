/*
 * Draws a film script: scenes, action, who speaks, how and what, and the cuts (S1-E16-90; the
 * website's S1-E3-25, `.tmc-script` in src/styles/index.css).
 * Who calls it: ReaderText.
 * What it calls next: RunsText, and ChapterPartView for everything else.
 *
 * On a phone the lines start at fixed places, on wider windows at parts of the text's width. The
 * writer's own letters stay in the text; only the page shows names and scenes in capitals.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.em
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.core.rules.ScriptKind
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.theme.WindowWidth
import tech.ghemotoc.ui.theme.windowWidthOf

/** Sizes beside the words of the script. */
private const val LABEL_SIZE = 0.78f
private const val TRANSITION_SIZE = 0.72f
private const val BRACKET_SIZE = 0.9f

/** Between the letters of a name in capitals. */
private const val CAPITALS_SPACING = 0.06

/** Where a line starts and ends: [onPhone] from the start, or parts of a wider text. */
private class LineRoom(val onPhone: Dp, val before: Float, val after: Float)

@Composable
private fun roomOf(kind: ScriptKind): LineRoom? = when (kind) {
    ScriptKind.CHARACTER -> LineRoom(GhemotocSpace.scriptCharacter, before = 0.33f, after = 0f)
    ScriptKind.DIALOGUE -> LineRoom(GhemotocSpace.scriptDialogue, before = 0.17f, after = 0.22f)
    ScriptKind.BRACKET -> LineRoom(GhemotocSpace.scriptBracket, before = 0.25f, after = 0.25f)
    else -> null
}

/** One block of the script. */
@Composable
fun ScriptPartView(part: ScriptPart, chapter: ChapterAnswer, look: TextLook, marks: TextMarks = NoMarks) {
    when (part) {
        is ScriptPart.Line -> LineView(part, chapter.story.languageCode, look, marks)
        is ScriptPart.Speech -> Column(Modifier.fillMaxWidth()) {
            part.lines.forEach { ScriptPartView(it, chapter, look) }
        }
        is ScriptPart.Other -> ChapterPartView(part.part, chapter, look)
    }
}

/** The space under a part of the script. */
internal val ScriptGap.size: Dp
    @Composable get() = when (this) {
        ScriptGap.NONE -> GhemotocSpace.none
        ScriptGap.UNDER_SCENE -> GhemotocSpace.medium
        ScriptGap.LINES -> GhemotocSpace.scriptLines
        ScriptGap.ABOVE_SCENE -> GhemotocSpace.huge
    }

/** A line in the look and at the place of its kind. */
@Composable
private fun LineView(line: ScriptPart.Line, languageCode: String, look: TextLook, marks: TextMarks) {
    val isLabel = line.kind in setOf(ScriptKind.SCENE, ScriptKind.CHARACTER, ScriptKind.TRANSITION)
    val runs = if (isLabel) line.runs.inCapitals(languageCode) else line.runs
    // Words that readers put a note on are looked for as they are drawn.
    val drawnMarks = if (isLabel) TextMarks(marks.modifier, marks.words.map { inCapitals(it, languageCode) }, marks.placeOf) else marks
    val spoken = if (line.kind == ScriptKind.SCENE) Modifier.semantics { heading() } else Modifier
    Indented(roomOf(line.kind), marks.modifier.fillMaxWidth()) {
        RunsText(runs, look, Modifier.fillMaxWidth().then(spoken), style = styleOf(line, look), marks = drawnMarks)
    }
}

private fun List<TextRun>.inCapitals(languageCode: String): List<TextRun> =
    map { if (it is TextRun.Words) it.copy(text = inCapitals(it.text, languageCode)) else it }

@Composable
private fun styleOf(line: ScriptPart.Line, look: TextLook): TextStyle = when (line.kind) {
    ScriptKind.SCENE, ScriptKind.CHARACTER -> labelStyle(line, look, LABEL_SIZE)
    ScriptKind.TRANSITION -> labelStyle(line, look, TRANSITION_SIZE).copy(textAlign = TextAlign.End)
    ScriptKind.BRACKET -> look.scaled(BRACKET_SIZE).copy(color = GhemotocTokens.colors.meta)
    ScriptKind.ACTION, ScriptKind.DIALOGUE -> look.body
}

/** The look of a scene, a name and a cut. */
@Composable
private fun labelStyle(line: ScriptPart.Line, look: TextLook, size: Float): TextStyle {
    // Arabic, Hindi and others have no capitals, and space between their letters would pull words apart.
    val hasCapitals = line.runs.plainText.any { it.uppercaseChar() != it.lowercaseChar() }
    return look.scaled(size, FontWeight.SemiBold).copy(
        fontFamily = GhemotocTokens.fonts.body,
        color = GhemotocTokens.colors.heading,
        letterSpacing = if (hasCapitals) CAPITALS_SPACING.em else 0.em,
        textAlign = TextAlign.Start,
    )
}

/** Sets a line in from the side where its language starts. */
@Composable
private fun Indented(room: LineRoom?, modifier: Modifier, line: @Composable () -> Unit) {
    when {
        room == null -> Box(modifier) { line() }
        windowWidthOf(windowSize()) == WindowWidth.PHONE -> {
            // Large letters need the room more than the line needs its place.
            val start = if (hasLargeText()) room.onPhone / 2 else room.onPhone
            Box(modifier.padding(start = start)) { line() }
        }
        else -> Row(modifier) {
            Spacer(Modifier.weight(room.before))
            Box(Modifier.weight(1f - room.before - room.after)) { line() }
            if (room.after > 0f) Spacer(Modifier.weight(room.after))
        }
    }
}
