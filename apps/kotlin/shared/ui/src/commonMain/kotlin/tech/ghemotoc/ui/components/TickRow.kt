/*
 * A line with a box to tick: an ingredient, a tool, a step that is done (S1-E16-26; ChoiceRow with
 * a box on the design boards K01 and K02).
 * Who calls it: LayoutRowViews in the reader.
 * What it calls next: Material's checkbox, in the generated colors.
 *
 * The whole line is the control, so it is easy to hit with floury hands and a screen reader reads
 * its words and its state together; the box is only a picture of it.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.selection.toggleable
import androidx.compose.material3.Checkbox
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.TextStyle
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The line.
 *
 * @param line a small line under the words, or null.
 * @param style of the words; its color shows while the line isn't ticked.
 * @param fadesWhenTicked true where a tick means done, false where it means chosen.
 */
@Composable
internal fun TickRow(
    words: AnnotatedString,
    isTicked: Boolean,
    onTick: (Boolean) -> Unit,
    style: TextStyle,
    line: String? = null,
    fadesWhenTicked: Boolean = true,
) {
    Row(
        Modifier
            .fillMaxWidth()
            .toggleable(value = isTicked, role = Role.Checkbox, onValueChange = onTick)
            .heightIn(min = GhemotocSize.touch)
            .padding(vertical = GhemotocSpace.small),
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Checkbox(checked = isTicked, onCheckedChange = null)
        Column(Modifier.weight(1f)) {
            Text(words, style = if (isTicked && fadesWhenTicked) style.copy(color = GhemotocTokens.colors.meta) else style)
            if (line != null) Text(line, style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
        }
    }
}
