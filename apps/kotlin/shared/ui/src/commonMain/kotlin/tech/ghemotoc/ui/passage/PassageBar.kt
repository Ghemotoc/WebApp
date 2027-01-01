/*
 * What stands over the chapter while words are selected: a dot at each end and the bar with Note,
 * Quote, Copy and Share (S1-E16-36; board B12).
 * Who calls it: ReaderPage, over its list.
 * What it calls next: PassageChoice for the places and the moves; PassageActions for the buttons.
 */
package tech.ghemotoc.ui.passage

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.layout
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.positionInRoot
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.paneTitle
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.round
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.notes.ChosenWords
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.ads__sponsor__copy
import tech.ghemotoc.ui.resources.appReader__note
import tech.ghemotoc.ui.resources.appReader__selectedText
import tech.ghemotoc.ui.resources.forums__post__quote
import tech.ghemotoc.ui.resources.reading__reader__partComments__tooLong
import tech.ghemotoc.ui.resources.sharing__button__button
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocNightColors
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.theme.LocalGhemotocColors

/** The room a bar has: the page between the reader's own bars. @property gap between the bar and the words. */
class BarRoom(val width: Int, val top: Int, val bottom: Int, val gap: Int)

/**
 * Where the bar goes: over the words, or under them when there is no room above, in the middle of
 * them and never over the edge.
 *
 * @param under how much more room the dots need under the words.
 */
fun barPlace(bar: IntSize, words: Rect, room: BarRoom, under: Int): IntOffset {
    val above = words.top.toInt() - room.gap - bar.height
    val below = words.bottom.toInt() + under + room.gap
    val lowest = (room.bottom - bar.height).coerceAtLeast(room.top)
    val y = if (above >= room.top) above else below.coerceIn(room.top, lowest)
    val furthest = (room.width - bar.width - room.gap).coerceAtLeast(room.gap)
    return IntOffset((words.center.x.toInt() - bar.width / 2).coerceIn(room.gap, furthest), y)
}

/**
 * The dots and the bar.
 *
 * @param room what the reader's own bars take at the top and the foot.
 */
@Composable
internal fun PassageTools(choice: PassageChoice, actions: PassageActions, room: PaddingValues) {
    if (choice.passage == null) return
    var corner by remember { mutableStateOf(Offset.Zero) }
    // Empty itself, so a tap beside the bar still reaches the page.
    Box(Modifier.fillMaxSize().onGloballyPositioned { corner = it.positionInRoot() }) {
        SelectionDot(choice, isEnd = false) { corner }
        SelectionDot(choice, isEnd = true) { corner }
        val words = choice.words()
        if (words != null && !choice.isMoving) {
            PassageBar(words, choice, actions, Modifier.besideWords(choice, room) { corner })
        }
    }
}

/** Puts the bar beside the selected words, wherever they scroll; it isn't drawn while they are out of sight. */
@Composable
private fun Modifier.besideWords(choice: PassageChoice, room: PaddingValues, corner: () -> Offset): Modifier {
    val space = GhemotocSpace.small
    val dot = GhemotocSize.selectionHandle
    return layout { bar, limits ->
        val gap = space.roundToPx()
        val placed = bar.measure(limits.copy(minWidth = 0, minHeight = 0, maxWidth = (limits.maxWidth - 2 * gap).coerceAtLeast(0)))
        val top = room.calculateTopPadding().roundToPx() + gap
        val bottom = limits.maxHeight - room.calculateBottomPadding().roundToPx() - gap
        layout(limits.maxWidth, limits.maxHeight) {
            val words = choice.place()?.box?.translate(-corner()) ?: return@layout
            if (words.bottom < top || words.top > bottom) return@layout
            placed.place(barPlace(IntSize(placed.width, placed.height), words, BarRoom(limits.maxWidth, top, bottom, gap), dot.roundToPx()))
        }
    }
}

/** A dot under one end of the words. A finger moves it from word to word. */
@Composable
private fun SelectionDot(choice: PassageChoice, isEnd: Boolean, corner: () -> Offset) {
    val dot = GhemotocSize.selectionHandle
    val touch = GhemotocSize.touch
    var finger by remember { mutableStateOf(Offset.Zero) }
    Box(
        Modifier
            .layout { box, _ ->
                val placed = box.measure(Constraints.fixed(touch.roundToPx(), touch.roundToPx()))
                layout(0, 0) {
                    val place = choice.place() ?: return@layout
                    val end = (if (isEnd) place.end else place.start) - corner()
                    // The rest of the finger's room goes away from the words, so two dots under a short word don't meet.
                    val middle = (dot / 2).roundToPx()
                    val left = if (isEnd) -middle else middle - placed.width
                    placed.place(end.round() + IntOffset(left, 0))
                }
            }
            // A screen reader selects the whole paragraph through its own menu.
            .clearAndSetSemantics { }
            .pointerInput(choice, isEnd) {
                detectDragGestures(
                    onDragStart = {
                        val place = choice.place() ?: return@detectDragGestures
                        // The dot hangs under its line, so the finger speaks for the middle of that line.
                        finger = (if (isEnd) place.end else place.start) - Offset(0f, place.lineHeight / 2)
                        choice.grabbed(isEnd)
                    },
                    onDragEnd = choice::released,
                    onDragCancel = choice::released,
                ) { change, moved ->
                    change.consume()
                    finger += moved
                    choice.movedTo(finger)
                }
            },
        contentAlignment = if (isEnd) Alignment.TopStart else Alignment.TopEnd,
    ) {
        Box(Modifier.size(dot).background(GhemotocTokens.colors.link, CircleShape))
    }
}

/** The bar. Each button also ends the selection. */
@Composable
private fun PassageBar(words: ChosenWords, choice: PassageChoice, actions: PassageActions, modifier: Modifier) {
    val part = choice.passage?.part ?: return
    val shape = RoundedCornerShape(GhemotocRadii.field)
    val colors = LocalGhemotocColors.current
    // At night a dialog's fill is almost the page's own, so the bar takes the lighter one of a card.
    val fill = if (colors === GhemotocNightColors) colors.tint else colors.surfaceDialog
    val name = stringResource(Res.string.appReader__selectedText)
    val done = { act: () -> Unit ->
        choice.clear()
        act()
    }
    FlowRow(
        modifier
            .shadow(GhemotocSpace.small, shape)
            .background(fill, shape)
            .border(GhemotocFixed.line, colors.border, shape)
            .clip(shape)
            .semantics { paneTitle = name }
            .padding(horizontal = GhemotocSpace.tiny),
    ) {
        actions.note?.let { note ->
            if (words.fitsANote) {
                BarButton(stringResource(Res.string.appReader__note)) { done { note(part, words) } }
            } else {
                BarButton(stringResource(Res.string.reading__reader__partComments__tooLong), onClick = null)
            }
        }
        actions.quote?.let { quote -> BarButton(stringResource(Res.string.forums__post__quote)) { done { quote(part, words) } } }
        actions.copy?.let { copy -> BarButton(stringResource(Res.string.ads__sponsor__copy)) { done { copy(words.text) } } }
        actions.share?.let { share -> BarButton(stringResource(Res.string.sharing__button__button)) { done { share(part) } } }
    }
}

/** One button of the bar. @param onClick null for words that only say why there is no button. */
@Composable
private fun BarButton(name: String, onClick: (() -> Unit)?) {
    val press = if (onClick == null) Modifier else Modifier.clickable(role = Role.Button, onClick = onClick)
    Box(press.heightIn(min = GhemotocSize.touch).padding(horizontal = GhemotocSpace.medium), Alignment.Center) {
        Text(
            name,
            style = GhemotocText.buttonSmall,
            color = if (onClick == null) GhemotocTokens.colors.meta else GhemotocTokens.colors.heading,
        )
    }
}
