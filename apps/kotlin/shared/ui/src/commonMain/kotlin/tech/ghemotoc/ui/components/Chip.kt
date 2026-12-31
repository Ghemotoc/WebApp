/*
 * The chips of a list: filters that go on and off, and small drop-downs (APPS-HUB-5; S1-E16-17b).
 * Who calls it: the story lists, Search and the end of a chapter; LinkChip opens a page, and
 * RemoveChip takes off a filter (S1-E16-18b).
 * What it calls next: whatever the screen passes as onTap.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The chips beside each other; where the line is full they go on under it. @param from the side they start at. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun ChipRow(modifier: Modifier = Modifier, from: Alignment.Horizontal = Alignment.Start, chips: @Composable () -> Unit) {
    // No gap between lines: each chip has 6 dp above and below it, so 12 dp are there already.
    FlowRow(modifier, horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small, from)) { chips() }
}

/**
 * A chip that is on or off; on, it has a tick as well as a color.
 *
 * @param icon a line icon while it is off; decoration.
 * @param spokenName what a screen reader says when the words alone aren't enough.
 */
@Composable
fun Chip(words: String, isOn: Boolean, icon: ImageVector? = null, spokenName: String? = null, onTap: () -> Unit) {
    ChipBox(isOn, Modifier.toggleable(isOn, role = Role.Checkbox, onValueChange = { onTap() }), spokenName) {
        val shown = if (isOn) GhemotocIcons.Check else icon
        if (shown != null) Icon(shown, contentDescription = null, Modifier.size(GhemotocSize.iconSmall))
        Text(words, Modifier.weight(1f, fill = false), style = GhemotocText.chip)
    }
}

/**
 * A chip that opens a list of choices.
 *
 * @param current the choice in use.
 * @param spokenName the same with what it chooses, such as "Sort by: Newest".
 * @param isOn true when the choice makes the list shorter, so it looks like a filter that is on.
 */
@Composable
fun MenuChip(current: String, spokenName: String, isOn: Boolean = false, onOpen: () -> Unit) {
    ChipBox(isOn, Modifier.clickable(role = Role.DropdownList, onClick = onOpen), spokenName) {
        Text(current, Modifier.weight(1f, fill = false), style = GhemotocText.chip)
        DownChevron(LocalContentColor.current)
    }
}

/** A chip that opens a page, such as a kind of writing. @param spokenName said when the words alone aren't enough. */
@Composable
fun LinkChip(words: String, onOpen: () -> Unit, spokenName: String? = null) {
    ChipBox(isOn = false, Modifier.clickable(role = Role.Button, onClick = onOpen), spokenName) {
        Text(words, Modifier.weight(1f, fill = false), style = GhemotocText.chip)
    }
}

/** A chip that only says something, such as a tag of an entry: it isn't a button. */
@Composable
fun WordChip(words: String) {
    ChipBox(isOn = false, Modifier, spokenName = null) {
        Text(words, Modifier.weight(1f, fill = false), style = GhemotocText.chip)
    }
}

/** Something to add with one tap, such as a suggested tag. @param spokenName says so, such as "Add the tag Heist". */
@Composable
fun AddChip(words: String, spokenName: String, onAdd: () -> Unit) {
    ChipBox(isOn = false, Modifier.clickable(role = Role.Button, onClick = onAdd), spokenName) {
        Icon(GhemotocIcons.Plus, contentDescription = null, Modifier.size(GhemotocSize.iconSmall))
        Text(words, Modifier.weight(1f, fill = false), style = GhemotocText.chip)
    }
}

/** A filter that is on; a tap takes it off. @param spokenName says so, such as "Remove filter Tense". */
@Composable
fun RemoveChip(words: String, spokenName: String, onRemove: () -> Unit) {
    ChipBox(isOn = true, Modifier.clickable(role = Role.Button, onClick = onRemove), spokenName) {
        Text(words, Modifier.weight(1f, fill = false), style = GhemotocText.chip)
        Icon(GhemotocIcons.Close, contentDescription = null, Modifier.size(GhemotocSize.iconSmall))
    }
}

/** The box: 36 dp high, 48 to the finger. @param press what a tap does. */
@Composable
private fun ChipBox(isOn: Boolean, press: Modifier, spokenName: String?, content: @Composable RowScope.() -> Unit) {
    val colors = GhemotocTokens.colors
    val shape = RoundedCornerShape(GhemotocRadii.field)
    val spoken = if (spokenName == null) Modifier else Modifier.semantics { contentDescription = spokenName }
    CompositionLocalProvider(LocalContentColor provides if (isOn) colors.chipOnText else colors.heading) {
        Row(
            Modifier
                // With 36 dp this makes 48, and at large text two lines of chips still don't touch.
                .padding(vertical = GhemotocSpace.labelToField)
                .clip(shape)
                .background(if (isOn) colors.chipOn else colors.field)
                .border(GhemotocFixed.line, if (isOn) colors.chipOn else colors.controlBorder, shape)
                .then(press)
                .then(spoken)
                .heightIn(min = GhemotocSize.chip)
                .padding(horizontal = GhemotocSpace.chipSides, vertical = GhemotocSpace.chipEnds),
            horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.labelToField),
            verticalAlignment = Alignment.CenterVertically,
            content = content,
        )
    }
}
