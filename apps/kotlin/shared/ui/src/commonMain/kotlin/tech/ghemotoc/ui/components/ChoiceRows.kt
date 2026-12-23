/*
 * Rows a member picks from or switches (APPS-ME-1; boards J03, J09 and X20).
 * Who calls it: Settings and Edit shelf.
 * What it calls next: Material's radio button and switch, in the generated colours.
 *
 * The whole row is the control, so it is easy to hit and a screen reader reads its words and its
 * state together; the circle or switch inside is only a picture of it.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.selection.toggleable
import androidx.compose.material3.RadioButton
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** One of a few choices. */
@Composable
fun ChoiceRow(text: String, isPicked: Boolean, onPick: () -> Unit) {
    Row(
        Modifier
            .fillMaxWidth()
            .selectable(selected = isPicked, role = Role.RadioButton, onClick = onPick)
            .heightIn(min = GhemotocSize.touch),
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        RadioButton(selected = isPicked, onClick = null)
        Text(text, style = GhemotocText.body, color = GhemotocTokens.colors.body)
    }
}

/**
 * A heading with its choices under it.
 *
 * @param choices what can be picked, in order.
 * @param nameOf the words for a choice.
 * @param hint a help line under the choices.
 */
@Composable
fun <T> ChoiceGroup(
    title: String,
    choices: List<T>,
    picked: T,
    nameOf: @Composable (T) -> String,
    onPick: (T) -> Unit,
    hint: String? = null,
) {
    Column(Modifier.selectableGroup()) {
        SectionHeading(title, Modifier.padding(bottom = GhemotocSpace.tiny))
        choices.forEach { choice -> ChoiceRow(nameOf(choice), isPicked = choice == picked) { onPick(choice) } }
        if (hint != null) HintLine(hint, Modifier.padding(top = GhemotocSpace.tiny))
    }
}

/**
 * One thing that is on or off, with what it means under it.
 *
 * @param isLocked true when it can't be changed here; the hint then says why.
 */
@Composable
fun SwitchRow(text: String, hint: String?, isOn: Boolean, onChange: (Boolean) -> Unit, isLocked: Boolean = false) {
    Row(
        Modifier
            .fillMaxWidth()
            .toggleable(value = isOn, enabled = !isLocked, role = Role.Switch, onValueChange = onChange)
            .heightIn(min = GhemotocSize.rowShort)
            .padding(vertical = GhemotocSpace.small),
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.large),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
            Text(text, style = GhemotocText.label, color = GhemotocTokens.colors.heading)
            if (hint != null) HintLine(hint)
        }
        Switch(checked = isOn, onCheckedChange = null, enabled = !isLocked)
    }
}
