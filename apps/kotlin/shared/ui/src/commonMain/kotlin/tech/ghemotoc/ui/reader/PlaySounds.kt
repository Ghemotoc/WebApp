/*
 * Sound and music in an audio drama (S1-E16-90; the website's S1-E3-26, board D35).
 * Who calls it: PlayText, for the paragraphs of a play that are no speech and no direction.
 * What it calls next: soundKindOf() for the word in brackets; RunsText for what is heard.
 *
 * A line of sound is stored as "**[Sound]** Three knocks.", so an app that doesn't know it still
 * shows every word.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.semantics
import tech.ghemotoc.core.rules.SoundKind
import tech.ghemotoc.core.rules.bracketNameOf
import tech.ghemotoc.core.rules.soundKindOf
import tech.ghemotoc.ui.components.AppIcon
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** What is heard, beside the speaker's words in size. */
private const val HEARD_SIZE = 0.9f

/**
 * What is heard at one moment of an audio drama.
 *
 * @property word as the writer has it, in the story's language: "Sound", "Sunet".
 * @property line what is heard.
 */
data class SoundLine(val kind: SoundKind, val word: String, val line: List<TextRun>)

/** Reads a paragraph as a line of sound or music, or null for anything else. */
fun soundLine(part: ChapterPart): SoundLine? {
    val runs = (part as? ChapterPart.Paragraph)?.runs ?: return null
    val first = runs.firstOrNull() as? TextRun.Words ?: return null
    if (!first.isBold) return null
    val word = bracketNameOf(first.text) ?: return null
    val kind = soundKindOf(word) ?: return null
    return SoundLine(kind, word, withoutStart(runs.drop(1), 0))
}

/** A soft box, so nobody takes it for speech: the icon and its word, then what is heard. */
@Composable
internal fun SoundView(sound: SoundLine, look: TextLook, marks: TextMarks) {
    val colors = GhemotocTokens.colors
    Column(
        marks.modifier.fillMaxWidth()
            .clip(RoundedCornerShape(GhemotocRadii.field))
            .background(colors.surfaceBox)
            .padding(horizontal = GhemotocSpace.medium, vertical = GhemotocSpace.small)
            .semantics(mergeDescendants = true) { },
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny),
    ) {
        Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small), verticalAlignment = Alignment.CenterVertically) {
            val icon = if (sound.kind == SoundKind.MUSIC) GhemotocIcons.Music else GhemotocIcons.Speaker
            // The word beside it says the same, so the icon has no name of its own.
            AppIcon(icon, spokenName = null, size = GhemotocSize.iconSmall, tint = colors.meta)
            Text(sound.word, style = GhemotocText.meta, color = colors.meta)
        }
        if (sound.line.isNotEmpty()) {
            RunsText(sound.line, look, style = look.scaled(HEARD_SIZE).copy(color = colors.body), marks = marks)
        }
    }
}
