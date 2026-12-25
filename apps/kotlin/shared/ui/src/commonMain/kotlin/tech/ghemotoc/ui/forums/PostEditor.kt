/*
 * Where a post is written: the text and, under it, the five format buttons (S1-E16-24; board F04).
 * Who calls it: NewThreadWindow, and the window that changes a post.
 * What it calls next: FieldBox for the text, withFormat() for the buttons.
 */
package tech.ghemotoc.ui.forums

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.isTraversalGroup
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextRange
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.TextFieldValue
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.FieldBox
import tech.ghemotoc.ui.components.FieldLabel
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.IconButtonBox
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.forums__editor__format__bold
import tech.ghemotoc.ui.resources.forums__editor__format__italic
import tech.ghemotoc.ui.resources.forums__editor__format__label
import tech.ghemotoc.ui.resources.forums__editor__format__link
import tech.ghemotoc.ui.resources.forums__editor__format__linkWords
import tech.ghemotoc.ui.resources.forums__editor__format__list
import tech.ghemotoc.ui.resources.forums__editor__format__quote
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Drawn letters, the same in every language; their names are read out instead. */
private const val BOLD_SIGN = "B"
private const val ITALIC_SIGN = "I"

/** How many lines the empty field shows. */
private const val EMPTY_LINES = 8

/**
 * The field with its name above it and the buttons under it.
 *
 * @param label the field's name, also for screen readers.
 * @param placeholder the example in the empty field.
 * @param problem what to fix, or null.
 */
@Composable
internal fun PostEditor(
    label: String,
    value: TextFieldValue,
    onChange: (TextFieldValue) -> Unit,
    placeholder: String,
    problem: String?,
    isLocked: Boolean,
) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.labelToField)) {
        FieldLabel(label)
        FieldBox(
            value,
            onChange,
            label,
            typing = FieldTyping(KeyboardOptions(capitalization = KeyboardCapitalization.Sentences)),
            problem = problem,
            placeholder = placeholder,
            minLines = EMPTY_LINES,
            isLocked = isLocked,
        )
        if (problem != null) ProblemLine(problem)
        FormatBar(value, onChange)
    }
}

/** Bold, italic, quote, list and link. */
@Composable
private fun FormatBar(value: TextFieldValue, onChange: (TextFieldValue) -> Unit) {
    val linkWords = stringResource(Res.string.forums__editor__format__linkWords)
    val label = stringResource(Res.string.forums__editor__format__label)
    val press = { format: PostFormat -> onChange(value.with(format, linkWords)) }
    Row(
        Modifier.fillMaxWidth().semantics {
            contentDescription = label
            isTraversalGroup = true
        },
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
    ) {
        LetterButton(BOLD_SIGN, GhemotocText.titleCard, stringResource(Res.string.forums__editor__format__bold)) { press(PostFormat.Bold) }
        LetterButton(
            ITALIC_SIGN,
            GhemotocText.titleCard.copy(fontStyle = FontStyle.Italic),
            stringResource(Res.string.forums__editor__format__italic),
        ) { press(PostFormat.Italic) }
        IconButton(GhemotocIcons.Quote, stringResource(Res.string.forums__editor__format__quote), { press(PostFormat.Quote) })
        IconButton(GhemotocIcons.List, stringResource(Res.string.forums__editor__format__list), { press(PostFormat.List) })
        IconButton(GhemotocIcons.Link, stringResource(Res.string.forums__editor__format__link), { press(PostFormat.Link) })
    }
}

/** A button that is one letter in the look it gives. */
@Composable
private fun LetterButton(sign: String, style: TextStyle, spokenName: String, onPress: () -> Unit) =
    IconButtonBox(onPress, Modifier.semantics { contentDescription = spokenName }) {
        Text(sign, Modifier.clearAndSetSemantics { }, style = style, color = GhemotocTokens.colors.heading)
    }

/** The field after a press of [format]. */
private fun TextFieldValue.with(format: PostFormat, linkWords: String): TextFieldValue {
    val after = withFormat(TextSelection(text, selection.min, selection.max), format, linkWords)
    return TextFieldValue(after.text, TextRange(after.start, after.end))
}
