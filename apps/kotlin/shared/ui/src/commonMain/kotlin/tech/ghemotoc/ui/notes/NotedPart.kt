/*
 * A paragraph, a stanza or a speech that a note can be on, with the number of its notes beside it
 * (S1-E16-36; boards B02 and B12).
 * Who calls it: ReaderPage, for each such part of a chapter that a member reads.
 * What it calls next: ReaderText draws the words with the TextMarks from here; NotesWindow opens
 * from the number, from a long press on the words and from a screen reader's menu of actions.
 */
package tech.ghemotoc.ui.notes

import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.semantics.CustomAccessibilityAction
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.customActions
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.unit.TextUnit
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.reader.TextMarks
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.reading__reader__paragraphComments__add
import tech.ghemotoc.ui.resources.reading__reader__paragraphComments__count
import tech.ghemotoc.ui.resources.reading__reader__paragraphComments__writerAnswered
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * What a finger can do on the words.
 *
 * @property onTap what a tap anywhere on the page does.
 * @property onOpen opens the notes, on the sentence at a place in [lines] or on the whole part.
 * @property lines the sentences a finger can point at; none for a stanza and a speech.
 */
class NoteTouch(val onTap: () -> Unit, val onOpen: (line: Int?) -> Unit, val lines: List<TextLine> = emptyList())

/**
 * The part.
 *
 * @param lineHeight of the words, so that the number stands on their first line.
 * @param content draws the words with the marks it is given.
 */
@Composable
internal fun NotedPart(notes: PartNotes, touch: NoteTouch, lineHeight: TextUnit, content: @Composable (TextMarks) -> Unit) {
    val spokenName = spokenCount(notes)
    // Large text needs the whole width: the notes then open from the words alone, as on the boards.
    val hasNumber = notes.count > 0 && !hasLargeText()
    Box {
        content(noteMarks(notes, touch, spokenName.takeUnless { hasNumber }))
        if (hasNumber) NoteNumber(notes.count, spokenName, lineHeight, Modifier.align(Alignment.TopEnd)) { touch.onOpen(null) }
    }
}

/** "3 comments on this paragraph, the writer answered", or "Comment on this paragraph". */
@Composable
private fun spokenCount(notes: PartNotes): String {
    if (notes.count == 0) return stringResource(Res.string.reading__reader__paragraphComments__add)
    val count = pluralStringResource(Res.plurals.reading__reader__paragraphComments__count, notes.count, notes.count)
    return if (notes.isAnswered) stringResource(Res.string.reading__reader__paragraphComments__writerAnswered, count) else count
}

/** What the notes add to the words. @param actionName a screen reader's way in, or null while the number is one. */
@Composable
private fun noteMarks(notes: PartNotes, touch: NoteTouch, actionName: String?): TextMarks {
    val haptics = LocalHapticFeedback.current
    var layout by remember { mutableStateOf<TextLayoutResult?>(null) }
    // The listener outlives a new count, so it always does what the newest one says.
    val currentTouch by rememberUpdatedState(touch)
    val gestures = Modifier.pointerInput(Unit) {
        detectTapGestures(
            onTap = { currentTouch.onTap() },
            onLongPress = { finger ->
                haptics.performHapticFeedback(HapticFeedbackType.LongPress)
                currentTouch.onOpen(layout?.let { lineUnder(finger, it, currentTouch.lines) })
            },
        )
    }
    val spoken = if (actionName == null) {
        Modifier
    } else {
        Modifier.semantics {
            customActions = listOf(CustomAccessibilityAction(actionName) {
                touch.onOpen(null)
                true
            })
        }
    }
    // A poem's lines are drawn one by one, so words over two lines are looked for line by line.
    return TextMarks(spoken.then(gestures), notes.words.flatMap { it.split('\n') }, onLaidOut = { layout = it })
}

/** The sentence under the [finger]. */
private fun lineUnder(finger: Offset, layout: TextLayoutResult, lines: List<TextLine>): Int? =
    lineAt(lines, layout.getOffsetForPosition(finger))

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
