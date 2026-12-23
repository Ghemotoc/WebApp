/*
 * The six boxes for a log-in code (APPS-3f; boards H05c and, at the largest text, H05g).
 * Who calls it: LogInPage.
 * What it calls next: one BasicTextField under the six boxes, so pasting, deleting and the
 * phone's own "code from Mail" suggestion work as in any field, and a screen reader meets one
 * field instead of six.
 */
package tech.ghemotoc.ui.signin

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.autofill.ContentType
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.contentType
import androidx.compose.ui.semantics.error
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** From this text size on, a digit no longer fits its box on a small phone. */
private const val LARGE_TEXT = 1.5f

/** A number keyboard whose corner key sends the code. */
private val codeKeyboard = KeyboardOptions(keyboardType = KeyboardType.Number, imeAction = ImeAction.Done)

/**
 * The code field, focused as soon as it shows.
 *
 * @param label "6-digit code".
 * @param problem what went wrong with the last code, or null.
 * @param onDone the keyboard's corner key.
 */
@Composable
internal fun CodeField(label: String, code: String, onChange: (String) -> Unit, problem: String?, onDone: () -> Unit) {
    val focus = remember { FocusRequester() }
    LaunchedEffect(Unit) { focus.requestFocus() }
    if (LocalDensity.current.fontScale >= LARGE_TEXT) {
        val typing = FieldTyping(codeKeyboard, onDone, ContentType.SmsOtpCode)
        TextField(
            label,
            code,
            onChange,
            fieldModifier = Modifier.focusRequester(focus),
            typing = typing,
            problem = problem,
        )
        return
    }
    // The line above the boxes says what they are for, so their name is for screen readers only.
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.labelToField)) {
        BasicTextField(
            value = code,
            onValueChange = onChange,
            modifier = Modifier.focusRequester(focus).fillMaxWidth().semantics {
                contentDescription = label
                contentType = ContentType.SmsOtpCode
                if (problem != null) error(problem)
            },
            singleLine = true,
            keyboardOptions = codeKeyboard,
            keyboardActions = KeyboardActions { onDone() },
            // The boxes show the digits, so the field's own text isn't drawn.
            decorationBox = { CodeBoxes(code, hasProblem = problem != null) },
        )
        if (problem != null) ProblemLine(problem)
    }
}

/** Six boxes; the next one to fill has the focus edge. */
@Composable
private fun CodeBoxes(code: String, hasProblem: Boolean) {
    val colors = GhemotocTokens.colors
    val shape = RoundedCornerShape(GhemotocRadii.field)
    Row(Modifier.fillMaxWidth().widthIn(max = GhemotocSize.widestCode), horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        repeat(CODE_LENGTH) { place ->
            val isNext = place == code.length
            val edge = when {
                hasProblem -> colors.destructive
                isNext -> colors.focusRing
                else -> colors.controlBorder
            }
            Box(
                Modifier
                    .weight(1f)
                    .heightIn(min = GhemotocSize.fieldTall)
                    .background(colors.field, shape)
                    .border(if (isNext) GhemotocFixed.lineThick else GhemotocFixed.line, edge, shape),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    code.getOrNull(place)?.toString().orEmpty(),
                    style = GhemotocText.codeDigit,
                    color = colors.heading,
                )
            }
        }
    }
}
