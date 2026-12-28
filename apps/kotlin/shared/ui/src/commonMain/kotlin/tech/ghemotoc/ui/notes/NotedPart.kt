/*
 * A paragraph, a stanza or a speech that a note can be on, with the number of its notes beside it
 * (S1-E16-36; boards B02 and B12).
 * Who calls it: ReaderPage, for each such part of a chapter.
 * What it calls next: ChoosablePart draws the words, whose own menu opens the notes too; the number
 * opens them from here.
 */
package tech.ghemotoc.ui.notes

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.TextUnit
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.reading__reader__paragraphComments__count
import tech.ghemotoc.ui.resources.reading__reader__paragraphComments__writerAnswered
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The part with its number.
 *
 * @param lineHeight of the words, so that the number stands on their first line.
 * @param onOpen opens the notes.
 * @param content draws the words.
 */
@Composable
internal fun NotedPart(notes: PartNotes?, lineHeight: TextUnit, onOpen: () -> Unit, content: @Composable () -> Unit) {
    Box {
        content()
        // Large text needs the whole width: the notes then open from the words alone, as on the boards.
        if (notes != null && notes.count > 0 && !hasLargeText()) {
            NoteNumber(notes.count, spokenCount(notes), lineHeight, Modifier.align(Alignment.TopEnd), onOpen)
        }
    }
}

/** "3 comments on this paragraph, the writer answered". */
@Composable
private fun spokenCount(notes: PartNotes): String {
    val count = pluralStringResource(Res.plurals.reading__reader__paragraphComments__count, notes.count, notes.count)
    return if (notes.isAnswered) stringResource(Res.string.reading__reader__paragraphComments__writerAnswered, count) else count
}

/** The number, in the margin beside the first line, with room for a finger around it. */
@Composable
private fun NoteNumber(count: Int, spokenName: String, lineHeight: TextUnit, modifier: Modifier, onOpen: () -> Unit) {
    val touch = GhemotocSize.touch
    val firstLine = with(LocalDensity.current) { lineHeight.toDp() }
    Box(
        modifier
            .offset(x = GhemotocSpace.readerMargin, y = (firstLine - touch) / 2)
            .size(touch)
            .clickable(role = Role.Button, onClick = onOpen)
            .semantics { contentDescription = spokenName }
            .padding(end = GhemotocSpace.small),
        contentAlignment = Alignment.CenterEnd,
    ) {
        Text("$count", style = GhemotocText.buttonSmall, color = GhemotocTokens.colors.link)
    }
}
