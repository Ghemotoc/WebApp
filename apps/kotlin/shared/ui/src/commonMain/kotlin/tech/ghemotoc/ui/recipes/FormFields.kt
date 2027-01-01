/*
 * The fields a recipe or a how-to is written in (S1-E16-44; boards D26 to D27b of 28 Dec 2026).
 * Who calls it: RecipeForm, HowToForm and RowFields.
 * What it calls next: the shared TextField and PickField.
 */
package tech.ghemotoc.ui.recipes

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.KeyboardType
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.FieldBox
import tech.ghemotoc.ui.components.FieldLabel
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickField
import tech.ghemotoc.ui.components.PickMenu
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.editor__footnote__count
import tech.ghemotoc.ui.theme.GhemotocSpace

/** From this part of its limit on, a field says how long its text is. */
private const val NEARLY_FULL = 0.9

/** The lines a longer text is high before anything is typed. */
internal const val LONG_TEXT_LINES = 3

/**
 * A text field that takes at most [limit] characters; near the limit it says how many are used.
 *
 * @param isLabelShown false where the window's own title is the name; screen readers still hear [label].
 */
@Composable
internal fun LimitedField(
    label: String,
    value: String,
    limit: Int,
    onType: (String) -> Unit,
    fieldModifier: Modifier = Modifier,
    hint: String? = null,
    problem: String? = null,
    minLines: Int = 1,
    placeholder: String? = null,
    isLabelShown: Boolean = true,
) {
    val count = if (value.length < limit * NEARLY_FULL) null else stringResource(Res.string.editor__footnote__count, value.length, limit)
    val typing = FieldTyping(KeyboardOptions(capitalization = KeyboardCapitalization.Sentences))
    val type = { typed: String -> onType(cutTo(typed, limit)) }
    if (isLabelShown) {
        TextField(
            label, value, type,
            fieldModifier = fieldModifier, typing = typing, problem = problem, hint = count ?: hint, placeholder = placeholder, minLines = minLines,
        )
    } else {
        Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.labelToField)) {
            FieldBox(value, type, label, fieldModifier, typing, problem, placeholder, minLines = minLines)
            if (problem != null) ProblemLine(problem) else (count ?: hint)?.let { HintLine(it) }
        }
    }
}

/** The first [limit] characters; a sign made of two stays whole or goes whole. */
fun cutTo(text: String, limit: Int): String {
    if (text.length <= limit) return text
    val end = if (text[limit - 1].isHighSurrogate()) limit - 1 else limit
    return text.substring(0, end)
}

/** A field for a number of the page. @param hint what is counted, such as "Minutes". */
@Composable
internal fun NumberBox(
    page: LayoutPage,
    field: NumberField,
    label: String,
    fieldModifier: Modifier = Modifier,
    hint: String? = null,
    problem: String? = null,
) = TextField(
    label,
    page.numberIn(field),
    { page.typeNumber(field, it) },
    fieldModifier = fieldModifier,
    typing = FieldTyping(numberKeys(isWhole = field != NumberField.Serves)),
    hint = hint,
    problem = problem,
)

/** The keyboard for an amount, or for whole numbers only. */
internal fun numberKeys(isWhole: Boolean) = KeyboardOptions(keyboardType = if (isWhole) KeyboardType.Number else KeyboardType.Decimal)

/** Fields beside each other; under each other when the text is large. */
@Composable
internal fun FieldLine(vararg fields: @Composable () -> Unit) {
    if (hasLargeText()) {
        Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) { fields.forEach { it() } }
    } else {
        Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
            fields.forEach { field -> Box(Modifier.weight(1f)) { field() } }
        }
    }
}

/**
 * A field with a list to pick from.
 *
 * @param prompt what the closed field says before a choice, or null when there always is one.
 */
@Composable
internal fun <Value> PickBox(
    label: String,
    choices: List<PickChoice<Value>>,
    picked: Value?,
    modifier: Modifier = Modifier,
    prompt: String? = null,
    onPick: (Value) -> Unit,
) {
    var isOpen by remember { mutableStateOf(false) }
    val chosen = choices.find { it.value == picked }?.name
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.labelToField)) {
        FieldLabel(label)
        Box {
            val shown = chosen ?: prompt.orEmpty()
            PickField(shown, isChosen = chosen != null, listOfNotNull(label, chosen).joinToString(", "), modifier) { isOpen = true }
            PickMenu(isOpen, choices, picked, onPick, onClose = { isOpen = false })
        }
    }
}
