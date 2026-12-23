/*
 * A text field with its label above and its problem below (APPS-3f; the canvas's .field: the
 * label stays visible while typing, unlike Material's label inside the field).
 * Who calls it: Log in and Join free.
 * What it calls next: Material 3's OutlinedTextField, so typing, selection, paste and the phone's
 * password manager behave as people expect.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextFieldColors
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.autofill.ContentType
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.contentType
import androidx.compose.ui.semantics.error
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.VisualTransformation
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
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
 * A labelled one-line field.
 *
 * @param label the field's name, above it and read by screen readers.
 * @param modifier the whole field with its label.
 * @param fieldModifier the box itself, for its focus.
 * @param problem what to fix, or null.
 * @param hint a short help line, shown while there is no [problem].
 * @param trailing a button inside the field's end, such as Show password.
 * @param minLines more than one for a longer text, which then grows with what is typed.
 */
@Composable
fun LabelledField(
    label: String,
    value: String,
    onValueChange: (String) -> Unit,
    modifier: Modifier = Modifier,
    fieldModifier: Modifier = Modifier,
    typing: FieldTyping = FieldTyping(),
    problem: String? = null,
    hint: String? = null,
    trailing: (@Composable () -> Unit)? = null,
    minLines: Int = 1,
) {
    Column(modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.labelToField)) {
        FieldLabel(label)
        OutlinedTextField(
            value = value,
            onValueChange = onValueChange,
            modifier = fieldModifier.fillMaxWidth().heightIn(min = GhemotocSize.field).semantics {
                contentDescription = label
                if (problem != null) error(problem)
                if (typing.autofill != null) contentType = typing.autofill
            },
            singleLine = minLines == 1,
            minLines = minLines,
            isError = problem != null,
            textStyle = GhemotocText.long,
            trailingIcon = trailing,
            visualTransformation = typing.look,
            keyboardOptions = typing.keyboard,
            keyboardActions = typing.onKeyboardDone?.let { done -> KeyboardActions { done() } }
                ?: KeyboardActions.Default,
            shape = RoundedCornerShape(GhemotocRadii.field),
            colors = fieldColors(),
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

/** A short help line. */
@Composable
fun HintLine(text: String, modifier: Modifier = Modifier) {
    Text(text, modifier, style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
}

/** The generated colours, so no Material default shows through. */
@Composable
private fun fieldColors(): TextFieldColors {
    val colors = GhemotocTokens.colors
    return OutlinedTextFieldDefaults.colors(
        focusedContainerColor = colors.field,
        unfocusedContainerColor = colors.field,
        errorContainerColor = colors.field,
        focusedTextColor = colors.ink,
        unfocusedTextColor = colors.ink,
        errorTextColor = colors.ink,
        focusedBorderColor = colors.focusRing,
        unfocusedBorderColor = colors.controlBorder,
        errorBorderColor = colors.destructive,
        cursorColor = colors.link,
        errorCursorColor = colors.destructive,
    )
}
