/*
 * A paragraph, a stanza or a speech whose words can be selected (S1-E16-36; board B12).
 * Who calls it: ReaderPage, for each part of a chapter where the reader can do something with words.
 * What it calls next: PassageChoice for a long press; the notes for a tap on underlined words. A
 * screen reader gets the same as actions of the paragraph, because a long press is hard there. The
 * meaning of one word is among them: it opens a list of the paragraph's words (S1-E16-91).
 */
package tech.ghemotoc.ui.passage

import androidx.compose.foundation.gestures.detectDragGesturesAfterLongPress
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.positionInRoot
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.semantics.CustomAccessibilityAction
import androidx.compose.ui.semantics.customActions
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.notes.PartNotes
import tech.ghemotoc.ui.reader.TextMarks
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.ads__sponsor__copy
import tech.ghemotoc.ui.resources.appReader__lookUpWord
import tech.ghemotoc.ui.resources.comments__paragraph__notesTitleLoading
import tech.ghemotoc.ui.resources.forums__post__quote
import tech.ghemotoc.ui.resources.reading__reader__partComments__comment
import tech.ghemotoc.ui.resources.sharing__button__button
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The part.
 *
 * @property index its place in the chapter.
 * @property plain its text without footnotes.
 * @property notes the notes on it, or null where nobody can leave one.
 * @property actions what can be done with its words.
 */
class PassagePart(val index: Int, val plain: String, val notes: PartNotes?, val actions: PassageActions)

/**
 * The words with their gestures.
 *
 * @param onTap what a tap does while nothing is selected.
 * @param content draws the words with the marks it is given.
 */
@Composable
internal fun ChoosablePart(part: PassagePart, choice: PassageChoice, onTap: () -> Unit, content: @Composable (TextMarks) -> Unit) {
    val picker = choice.pickerOf(part.index, part.plain)
    val color = GhemotocTokens.colors.chapterSelection
    val notedWords = part.notes?.words.orEmpty()
    val tapped = { finger: Offset ->
        val character = picker.characterAt(finger)
        val openNotes = part.actions.note
        when {
            choice.passage != null -> choice.clear()
            openNotes != null && character != null && isOnNotedWords(part.plain, notedWords, character) -> openNotes(part.index, null)
            else -> onTap()
        }
    }
    val marks = TextMarks(
        Modifier.spokenActions(part, choice).selecting(part.index, choice, tapped),
        // A poem's lines are drawn one by one, so words over two lines are looked for line by line.
        notedWords.flatMap { it.split('\n') },
        // Kept, because a new modifier each time would place the text again and again.
        remember(picker, color) {
            { line -> picker.placeOf(line, color) { choice.passage?.takeIf { it.part == part.index }?.words } }
        },
    )
    content(marks)
}

/** A long press selects a word and dragging adds words; a tap goes to [onTap] with its place in the app. */
@Composable
private fun Modifier.selecting(index: Int, choice: PassageChoice, onTap: (Offset) -> Unit): Modifier {
    val haptics = LocalHapticFeedback.current
    var place by remember { mutableStateOf<LayoutCoordinates?>(null) }
    // The listener outlives a new count of notes, so it always does what the newest one says.
    val currentTap by rememberUpdatedState(onTap)
    val inApp = { finger: Offset -> finger + (place?.takeIf { it.isAttached }?.positionInRoot() ?: Offset.Zero) }
    return onGloballyPositioned { place = it }
        .pointerInput(Unit) { detectTapGestures { currentTap(inApp(it)) } }
        .pointerInput(index, choice) {
            detectDragGesturesAfterLongPress(
                onDragStart = { finger ->
                    if (choice.pressed(index, inApp(finger))) haptics.performHapticFeedback(HapticFeedbackType.LongPress)
                },
                onDragEnd = choice::released,
                onDragCancel = choice::released,
            ) { change, _ ->
                change.consume()
                choice.movedTo(inApp(change.position))
            }
        }
}

/** The same actions on the whole part, in a screen reader's own menu. */
@Composable
private fun Modifier.spokenActions(part: PassagePart, choice: PassageChoice): Modifier {
    val actions = part.actions
    val whole = { wordsAt(part.plain, WordSpan(0, part.plain.length)) }
    val hasNotes = part.notes != null && part.notes.count > 0
    val named = listOfNotNull(
        actions.note?.takeIf { hasNotes }?.let { Res.string.comments__paragraph__notesTitleLoading to { it(part.index, null) } },
        actions.note?.let { Res.string.reading__reader__partComments__comment to { it(part.index, null) } },
        actions.quote?.let { Res.string.forums__post__quote to { it(part.index, whole()) } },
        actions.copy?.let { Res.string.ads__sponsor__copy to { it(whole().text) } },
        actions.share?.let { Res.string.sharing__button__button to { it(part.index) } },
        actions.meaning?.takeIf { part.plain.any(Char::isLetter) }?.let { Res.string.appReader__lookUpWord to { choice.listWords(part.index) } },
    ).map { (name, act) ->
        CustomAccessibilityAction(stringResource(name)) {
            act()
            true
        }
    }
    return semantics { customActions = named }
}
