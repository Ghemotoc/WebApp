/*
 * A list of rows that can be opened, moved and removed: ingredients, materials, steps, tips and
 * tools (S1-E16-44; boards D26 and D27 of 28 Dec 2026).
 * Who calls it: RecipeForm and HowToForm.
 * What it calls next: LayoutPage; RowDrag while a row is dragged.
 */
package tech.ghemotoc.ui.recipes

import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.detectVerticalDragGestures
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material3.Icon
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.semantics.CustomAccessibilityAction
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.customActions
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.zIndex
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.BarMenu
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.LocalIsOpenRow
import tech.ghemotoc.ui.components.MenuLine
import tech.ghemotoc.ui.components.RowInGroup
import tech.ghemotoc.ui.components.RowLook
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__row__menu
import tech.ghemotoc.ui.resources.editor__footnote__edit
import tech.ghemotoc.ui.resources.editor__recipe__moveDown
import tech.ghemotoc.ui.resources.editor__recipe__moveUp
import tech.ghemotoc.ui.resources.editor__recipe__remove
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** What a row says. @property line a small line under it, or null. */
internal class RowText(val words: String, val line: String? = null, val isHeading: Boolean = false)

/** A row that adds something to a list. */
internal class AddRow(val words: String, val onAdd: () -> Unit)

/**
 * A list under its name, with the rows that add to it.
 *
 * @param place where the page scrolls to when this list is still empty at publishing.
 * @param note a line under the name, or null.
 * @param rows what each row says, in order.
 * @param adds what can be added; left out when the list is full.
 */
@Composable
internal fun RowsPart(
    page: LayoutPage,
    list: RowList,
    title: String,
    rows: List<RowText>,
    adds: List<AddRow>,
    place: Modifier = Modifier,
    note: String? = null,
) {
    Column(place.fillMaxWidth()) {
        SectionTitle(title)
        if (note != null) HintLine(note, Modifier.padding(vertical = GhemotocSpace.small))
        MovableRows(page, list, rows)
        if (!page.hasRoomIn(list)) return@Column
        adds.forEachIndexed { index, add ->
            RowInGroup(isLast = index == adds.lastIndex) {
                SettingRow(add.words, add.onAdd, icon = GhemotocIcons.Plus, hasArrow = false)
            }
        }
    }
}

@Composable
private fun MovableRows(page: LayoutPage, list: RowList, rows: List<RowText>) {
    val drag = remember(page, list) { RowDrag { index, by -> page.moveRow(list, index, by) } }
    val count by rememberUpdatedState(rows.size)
    val isPanelOpen = LocalHasRowPanel.current
    rows.forEachIndexed { index, row ->
        val open = page.open
        val isOpen = isPanelOpen && open != null && !open.isNew && open.list == list && open.index == index
        val isDragged = drag.row == index
        val lifted = if (isDragged) Modifier.zIndex(1f).background(GhemotocTokens.colors.editorPaper) else Modifier
        Box(
            Modifier
                .onSizeChanged { drag.measured(index, it.height) }
                // Read while drawing only, so the list isn't built again for every step of the finger.
                .graphicsLayer { translationY = if (drag.row == index) drag.distance else 0f }
                .then(lifted),
        ) {
            CompositionLocalProvider(LocalIsOpenRow provides isOpen) {
                MovableRow(page, RowPlace(list, index, rows.size), row, handle = {
                    // The handle belongs to the place, not to the row: the finger goes on when two rows swap.
                    DragHandle(drag, index) { count }
                })
            }
        }
    }
}

/** Where a row stands. */
private class RowPlace(val list: RowList, val index: Int, val count: Int) {
    val isFirst: Boolean get() = index == 0
    val isLast: Boolean get() = index == count - 1
}

@Composable
private fun MovableRow(page: LayoutPage, place: RowPlace, row: RowText, handle: @Composable () -> Unit) {
    val up = stringResource(Res.string.editor__recipe__moveUp)
    val down = stringResource(Res.string.editor__recipe__moveDown)
    val move = { by: Int -> page.moveRow(place.list, place.index, by) }
    val moves = listOfNotNull(
        CustomAccessibilityAction(up) { move(-1).let { true } }.takeUnless { place.isFirst },
        CustomAccessibilityAction(down) { move(1).let { true } }.takeUnless { place.isLast },
    )
    val style = if (row.isHeading) GhemotocText.label else GhemotocText.body
    val color = if (row.isHeading) GhemotocTokens.colors.heading else GhemotocTokens.colors.ink
    ListRow(
        row.words,
        line = row.line,
        look = RowLook(style, color, GhemotocText.meta, linesUnder = Int.MAX_VALUE, titleLines = Int.MAX_VALUE),
        onOpen = { page.openRow(place.list, place.index) },
        modifier = Modifier.semantics { customActions = moves },
        before = handle,
        after = {
            BarMenu(stringResource(Res.string.appWrite__row__menu, row.words)) { close ->
                MenuLine(stringResource(Res.string.editor__footnote__edit), close) { page.openRow(place.list, place.index) }
                if (!place.isFirst) MenuLine(up, close) { move(-1) }
                if (!place.isLast) MenuLine(down, close) { move(1) }
                MenuLine(stringResource(Res.string.editor__recipe__remove), close) { page.removeRow(place.list, place.index) }
            }
        },
    )
}

/** The six dots; screen readers have Move up and Move down instead. @param count how many rows there are now. */
@Composable
private fun DragHandle(drag: RowDrag, index: Int, count: () -> Int) {
    Box(
        Modifier
            .size(width = GhemotocSize.icon, height = GhemotocSize.touch)
            .pointerInput(drag, index) {
                detectVerticalDragGestures(
                    onDragStart = { drag.start(index) },
                    onDragEnd = drag::end,
                    onDragCancel = drag::end,
                ) { change, by ->
                    change.consume()
                    drag.move(by, count())
                }
            }
            .clearAndSetSemantics { },
        contentAlignment = Alignment.Center,
    ) {
        Icon(GhemotocIcons.Grip, contentDescription = null, Modifier.size(GhemotocSize.icon), tint = GhemotocTokens.colors.meta)
    }
}
