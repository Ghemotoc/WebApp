/*
 * The box of a text field, without a label (S1-E16-17b).
 * Who calls it: TextField, and the search bar, whose name only screen readers need.
 * What it calls next: Compose's own BasicTextField, so typing, selection, paste and the password
 * manager behave as people expect. Material's field is always 56 dp high; this one is 44 on iPhone
 * and 48 on Android (Robert, 23 Dec 2026: "Things are oversized where they shouldn't be").
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsFocusedAsState
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.contentType
import androidx.compose.ui.semantics.error
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.TextFieldValue
import androidx.compose.ui.unit.max
import tech.ghemotoc.ui.inbox.words
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.theme.whileTyping

/**
 * A field.
 *
 * @param spokenName the field's name for screen readers.
 * @param problem what to fix; it colors the edge and screen readers say it.
 * @param placeholder an example in the empty field, never the only name it has.
 * @param leading an icon or a button before the words.
 * @param trailing the same after them.
 * @param minLines more than one for a longer text, which then grows with what is typed.
 * @param maxLines how far it grows before the text scrolls inside it.
 * @param isLocked nobody can change the text now.
 */
@Composable
fun FieldBox(
    value: String,
    onValueChange: (String) -> Unit,
    spokenName: String,
    modifier: Modifier = Modifier,
    typing: FieldTyping = FieldTyping(),
    problem: String? = null,
    placeholder: String? = null,
    leading: (@Composable () -> Unit)? = null,
    trailing: (@Composable () -> Unit)? = null,
    minLines: Int = 1,
    maxLines: Int = if (minLines == 1) 1 else Int.MAX_VALUE,
    isLocked: Boolean = false,
) {
    // Compose's own text field keeps the cursor the same way when only the words are held outside.
    var held by remember { mutableStateOf(TextFieldValue(value)) }
    FieldBox(
        held.copy(text = value),
        onValueChange = { typed ->
            held = typed
            if (typed.text != value) onValueChange(typed.text)
        },
        spokenName, modifier, typing, problem, placeholder, leading, trailing, minLines, maxLines, isLocked,
    )
}

/**
 * The same field for a screen that also needs to know what is selected, such as one with buttons
 * for bold and links.
 *
 * @param value the words and the selection in them.
 */
@Composable
internal fun FieldBox(
    value: TextFieldValue,
    onValueChange: (TextFieldValue) -> Unit,
    spokenName: String,
    modifier: Modifier = Modifier,
    typing: FieldTyping = FieldTyping(),
    problem: String? = null,
    placeholder: String? = null,
    leading: (@Composable () -> Unit)? = null,
    trailing: (@Composable () -> Unit)? = null,
    minLines: Int = 1,
    maxLines: Int = if (minLines == 1) 1 else Int.MAX_VALUE,
    isLocked: Boolean = false,
) {
    val colors = GhemotocTokens.colors
    val touches = remember { MutableInteractionSource() }
    val isFocused by touches.collectIsFocusedAsState()
    BasicTextField(
        value = value,
        onValueChange = onValueChange,
        modifier = modifier.fillMaxWidth().semantics {
            contentDescription = spokenName
            if (problem != null) error(problem)
            if (typing.autofill != null) contentType = typing.autofill
        },
        enabled = !isLocked,
        // The box turns while somebody types in Arabic or Hebrew.
        textStyle = GhemotocText.body.byItsLetters().whileTyping().copy(color = if (isLocked) colors.meta else colors.ink),
        keyboardOptions = typing.keyboard,
        keyboardActions = typing.onKeyboardDone?.let { done -> KeyboardActions { done() } } ?: KeyboardActions.Default,
        singleLine = maxLines == 1,
        minLines = minLines,
        maxLines = maxLines,
        visualTransformation = typing.look,
        interactionSource = touches,
        cursorBrush = SolidColor(if (problem == null) colors.link else colors.destructive),
    ) { words ->
        FieldFrame(hasProblem = problem != null, isFocused, leading, trailing) {
            // The example is for the eye only: the field's name says what belongs here.
            if (value.text.isEmpty() && placeholder != null) {
                Text(placeholder, Modifier.clearAndSetSemantics { }, style = GhemotocText.body, color = colors.meta)
            }
            words()
        }
    }
}

/**
 * The edge, the fill and the places before and after the words. PickField draws the same.
 *
 * @param isFocused the edge is thicker while someone types.
 * @param startsAtTop the words stand at the top of a field taller than they are, not in its middle.
 */
@Composable
internal fun FieldFrame(
    hasProblem: Boolean,
    isFocused: Boolean,
    leading: (@Composable () -> Unit)? = null,
    trailing: (@Composable () -> Unit)? = null,
    startsAtTop: Boolean = false,
    words: @Composable BoxScope.() -> Unit,
) {
    val colors = GhemotocTokens.colors
    val shape = RoundedCornerShape(GhemotocRadii.field)
    val edge = when {
        hasProblem -> colors.destructive
        isFocused -> colors.focusRing
        else -> colors.controlBorder
    }
    Row(
        Modifier
            .fillMaxWidth()
            .heightIn(min = GhemotocSize.field)
            .background(colors.field, shape)
            .border(if (isFocused) GhemotocFixed.lineThick else GhemotocFixed.line, edge, shape),
        verticalAlignment = if (startsAtTop) Alignment.Top else Alignment.CenterVertically,
    ) {
        if (leading != null) FieldEnd(leading)
        Box(
            Modifier.weight(1f).padding(
                start = if (leading == null) GhemotocSpace.fieldSides else GhemotocSpace.none,
                end = if (trailing == null) GhemotocSpace.fieldSides else GhemotocSpace.none,
                top = GhemotocSpace.fieldEnds,
                bottom = GhemotocSpace.fieldEnds,
            ),
            content = words,
        )
        if (trailing != null) FieldEnd(trailing)
    }
}

/** An icon or a button in the field: 48 dp wide to the finger, never higher than the field. */
@Composable
private fun FieldEnd(content: @Composable () -> Unit) {
    Box(
        Modifier.widthIn(min = GhemotocSize.touch).heightIn(max = GhemotocSize.field),
        contentAlignment = Alignment.Center,
    ) { content() }
}
