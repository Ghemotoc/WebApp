/*
 * A text field with its label above and its problem below (APPS-3f; S1-E16-17b, LabelledField
 * before). The label stays visible while typing.
 * Who calls it: every form.
 * What it calls next: FieldBox, the box people type in.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.autofill.ContentType
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.VisualTransformation
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * How a field types.
 *
 * @property keyboard which keyboard opens and what its corner key does.
 * @property onKeyboardDone what the corner key does when it isn't "next field".
 * @property autofill what the phone's password manager may fill in, or null.
 * @property look hides a password, or shows the text as typed.
 */
class FieldTyping(
    val keyboard: KeyboardOptions = KeyboardOptions.Default,
    val onKeyboardDone: (() -> Unit)? = null,
    val autofill: ContentType? = null,
    val look: VisualTransformation = VisualTransformation.None,
)

/**
 * A labelled field.
 *
 * @param label the field's name, above it and read by screen readers.
 * @param modifier the whole field with its label.
 * @param fieldModifier the box itself, for its focus.
 * @param problem what to fix, or null.
 * @param hint a short help line, shown while there is no [problem].
 * @param trailing a button inside the field's end, such as Show password.
 * @param placeholder an example in the empty field.
 * @param minLines more than one for a longer text, which then grows with what is typed.
 * @param isLocked true while the form is on its way: the text stays, but nobody can change it.
 */
@Composable
fun TextField(
    label: String,
    value: String,
    onValueChange: (String) -> Unit,
    modifier: Modifier = Modifier,
    fieldModifier: Modifier = Modifier,
    typing: FieldTyping = FieldTyping(),
    problem: String? = null,
    hint: String? = null,
    trailing: (@Composable () -> Unit)? = null,
    placeholder: String? = null,
    minLines: Int = 1,
    isLocked: Boolean = false,
) {
    Column(modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.labelToField)) {
        FieldLabel(label)
        FieldBox(
            value,
            onValueChange,
            label,
            fieldModifier,
            typing,
            problem,
            placeholder,
            trailing = trailing,
            minLines = minLines,
            isLocked = isLocked,
        )
        when {
            problem != null -> ProblemLine(problem)
            hint != null -> HintLine(hint)
        }
    }
}

/** A field's visible name. The field itself carries it for screen readers, so it isn't read twice. */
@Composable
fun FieldLabel(label: String) {
    Text(
        label,
        modifier = Modifier.clearAndSetSemantics { },
        style = GhemotocText.label,
        color = GhemotocTokens.colors.heading,
    )
}

/** What to fix, read out as soon as it appears. */
@Composable
fun ProblemLine(text: String, modifier: Modifier = Modifier) {
    Text(
        text,
        modifier = modifier.semantics { liveRegion = LiveRegionMode.Polite },
        style = GhemotocText.meta,
        color = GhemotocTokens.colors.destructive,
    )
}

/** A short help line, or a line of facts. */
@Composable
fun HintLine(text: String, modifier: Modifier = Modifier) {
    FactsText(text, modifier, style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
}
