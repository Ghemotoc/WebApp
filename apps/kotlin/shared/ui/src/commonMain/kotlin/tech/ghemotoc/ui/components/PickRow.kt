/*
 * A row with a name and the choice in use, which opens the other choices in a menu (S1-E16-18b).
 * Who calls it: the Filter window, and the order above a writer's stories.
 * What it calls next: ListRow, and Material 3's drop-down menu, which scrolls when it is long.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Dp
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.theme.WithTextLimit

/** One line of the menu. @property name what the reader sees. */
class PickChoice<out Value>(val value: Value, val name: String)

/**
 * The row; all of it is one button.
 *
 * @param name what is chosen, such as "Sort by".
 * @param picked the choice in use; it has a tick in the menu. A long one, such as a story's title,
 *   stands under the name.
 */
@Composable
internal fun <Value> PickRow(name: String, choices: List<PickChoice<Value>>, picked: Value, onPick: (Value) -> Unit) {
    var isOpen by remember { mutableStateOf(false) }
    val current = nameOf(choices, picked)
    val isLong = current.length > LONGEST_VALUE
    ListRow(
        name,
        line = current.takeIf { isLong },
        look = RowLook(GhemotocText.body, GhemotocTokens.colors.heading, GhemotocText.meta),
        onOpen = { isOpen = true },
        end = if (isLong) null else RowEnd(current),
        after = {
            Box {
                DownChevron(GhemotocTokens.colors.heading)
                PickMenu(isOpen, choices, picked, onPick, onClose = { isOpen = false })
            }
        },
    )
}

/**
 * The choice in use as a link; it opens the others.
 *
 * @param label what is chosen, for screen readers.
 * @param roomUnder moves the words up inside the finger's 48, for a link that stands close under a title.
 */
@Composable
internal fun <Value> PickLink(
    label: String,
    choices: List<PickChoice<Value>>,
    picked: Value,
    roomUnder: Dp = GhemotocSpace.none,
    onPick: (Value) -> Unit,
) {
    var isOpen by remember { mutableStateOf(false) }
    val current = nameOf(choices, picked)
    val link = GhemotocTokens.colors.link
    Box {
        Row(
            Modifier
                .clip(RoundedCornerShape(GhemotocRadii.field))
                .clickable(role = Role.DropdownList) { isOpen = true }
                .semantics { contentDescription = "$label: $current" }
                .heightIn(min = GhemotocSize.touch)
                .padding(bottom = roomUnder),
            horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(current, Modifier.clearAndSetSemantics { }, style = GhemotocText.buttonSmall, color = link)
            DownChevron(link)
        }
        PickMenu(isOpen, choices, picked, onPick, onClose = { isOpen = false })
    }
}

/** The name of the choice in use; the first one stands in for a choice that is no longer offered. */
private fun <Value> nameOf(choices: List<PickChoice<Value>>, picked: Value): String =
    (choices.firstOrNull { it.value == picked } ?: choices.first()).name

/** The menu; picking a line closes it first. @param picked the choice in use, or null before there is one. */
@Composable
internal fun <Value> PickMenu(
    isOpen: Boolean,
    choices: List<PickChoice<Value>>,
    picked: Value?,
    onPick: (Value) -> Unit,
    onClose: () -> Unit,
) {
    DropdownMenu(isOpen, onDismissRequest = onClose, containerColor = GhemotocTokens.colors.paper) {
        // A menu is outside the page's theme on some phones, so the limit on large text is set again.
        WithTextLimit {
            choices.forEach { choice ->
                MenuLine(choice.name, onClose, isPicked = choice.value == picked) { onPick(choice.value) }
            }
        }
    }
}
