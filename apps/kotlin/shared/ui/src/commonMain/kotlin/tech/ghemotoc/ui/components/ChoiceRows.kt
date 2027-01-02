/*
 * Rows a member picks from or switches (APPS-ME-1; redrawn as rows of a list in S1-E16-22, boards
 * J03, J05 and J09).
 * Who calls it: Settings, Edit shelf, the publish window and every other list of choices.
 * What it calls next: ListRow, which gives the height, the room and the line under the row.
 *
 * The whole row is the control, so it is easy to hit and a screen reader reads its words and its
 * state together; the circle or switch inside is only a picture of it.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.semantics.Role
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The words of a choice or a switch. */
@Composable
private fun choiceLook(isLocked: Boolean = false) = RowLook(
    GhemotocText.body,
    if (isLocked) GhemotocTokens.colors.meta else GhemotocTokens.colors.heading,
    GhemotocText.meta,
)

/**
 * One of a few choices. A screen uses ChoiceRows, which also tells screen readers they belong together.
 *
 * @param hint what the choice means, under its name.
 * @param sample what it looks like, at the row's end, such as a color.
 */
@Composable
fun ChoiceRow(text: String, isPicked: Boolean, hint: String? = null, sample: @Composable () -> Unit = {}, onPick: () -> Unit) {
    ListRow(
        text,
        line = hint,
        look = choiceLook(),
        onOpen = null,
        modifier = Modifier.selectable(selected = isPicked, role = Role.RadioButton, onClick = onPick),
        before = { PickMark(isPicked) },
        after = sample,
    )
}

/**
 * The choices under each other, with a line between them.
 *
 * @param picked the one in use, or null before there is one.
 * @param nameOf the words for a choice.
 * @param hintOf what a choice means, or null.
 * @param sampleOf what a choice looks like, at the row's end.
 */
@Composable
fun <Choice> ChoiceRows(
    choices: List<Choice>,
    picked: Choice?,
    nameOf: @Composable (Choice) -> String,
    hintOf: @Composable (Choice) -> String? = { null },
    sampleOf: @Composable (Choice) -> Unit = {},
    onPick: (Choice) -> Unit,
) {
    Column(Modifier.selectableGroup()) {
        choices.forEachIndexed { place, choice ->
            RowInGroup(isLast = place == choices.lastIndex) {
                ChoiceRow(nameOf(choice), isPicked = choice == picked, hintOf(choice), { sampleOf(choice) }) { onPick(choice) }
            }
        }
    }
}

/**
 * One thing that is on or off.
 *
 * @param hint what it means, or null when the name says enough.
 * @param isLocked true when it can't be changed here; the hint then says why.
 */
@Composable
fun SwitchRow(text: String, hint: String?, isOn: Boolean, onChange: (Boolean) -> Unit, isLocked: Boolean = false) {
    ListRow(
        text,
        line = hint,
        look = choiceLook(isLocked),
        onOpen = null,
        modifier = Modifier.toggleable(value = isOn, enabled = !isLocked, role = Role.Switch, onValueChange = onChange),
        after = { SwitchMark(isOn, isLocked) },
    )
}

/**
 * One thing to tick off, such as a note (board E31).
 *
 * @param line what stands under the words, or null.
 * @param after what stands at the row's end, such as the dots.
 */
@Composable
fun CheckRow(text: String, line: String?, isTicked: Boolean, after: @Composable () -> Unit = {}, onTick: (Boolean) -> Unit) {
    ListRow(
        text,
        line = line,
        look = choiceLook(),
        onOpen = null,
        modifier = Modifier.toggleable(value = isTicked, role = Role.Checkbox, onValueChange = onTick),
        before = { TickMark(isTicked) },
        after = after,
    )
}

/** The small box; ticked, it is filled and has a tick. */
@Composable
private fun TickMark(isTicked: Boolean) = Mark(isTicked, RoundedCornerShape(GhemotocRadii.tail))

/** The circle; picked, it is filled and has a tick, so the color isn't the only sign. */
@Composable
private fun PickMark(isPicked: Boolean) = Mark(isPicked, CircleShape)

/** What both marks have in common. */
@Composable
private fun Mark(isPicked: Boolean, shape: Shape) {
    val colors = GhemotocTokens.colors
    val look = if (isPicked) {
        Modifier.background(colors.chipOn, shape)
    } else {
        Modifier.border(GhemotocFixed.lineThick, colors.controlBorder, shape)
    }
    Box(Modifier.size(GhemotocSize.pickMark).then(look), contentAlignment = Alignment.Center) {
        if (isPicked) {
            AppIcon(GhemotocIcons.Check, spokenName = null, size = GhemotocSize.pickTick, tint = colors.chipOnText)
        }
    }
}

/** The switch: its knob stands at the end when it is on. */
@Composable
private fun SwitchMark(isOn: Boolean, isLocked: Boolean) {
    val colors = GhemotocTokens.colors
    val fill = when {
        !isOn -> Color.Transparent
        isLocked -> colors.meta
        else -> colors.chipOn
    }
    val edge = if (isOn) fill else colors.controlBorder
    Box(
        Modifier
            .size(GhemotocSize.switchWidth, GhemotocSize.switchHeight)
            .background(fill, CircleShape)
            .border(GhemotocFixed.lineThick, edge, CircleShape)
            .padding(horizontal = GhemotocSpace.tiny),
        contentAlignment = if (isOn) Alignment.CenterEnd else Alignment.CenterStart,
    ) {
        Box(
            Modifier.size(GhemotocSize.switchKnob).background(if (isOn) colors.chipOnText else colors.controlBorder, CircleShape),
        )
    }
}
