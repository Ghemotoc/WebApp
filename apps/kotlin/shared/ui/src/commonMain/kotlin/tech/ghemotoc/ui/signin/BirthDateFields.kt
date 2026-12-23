/*
 * The date of birth as Day, Month and Year (APPS-3f; board H01). Boxes instead of a calendar:
 * nobody should scroll back thirty years to find their birthday.
 * Who calls it: JoinPage.
 * What it calls next: the shared field, and Material 3's menu for the months.
 */
package tech.ghemotoc.ui.signin

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.FieldLabel
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.PickField
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSignIn__months__april
import tech.ghemotoc.ui.resources.appSignIn__months__august
import tech.ghemotoc.ui.resources.appSignIn__months__december
import tech.ghemotoc.ui.resources.appSignIn__months__february
import tech.ghemotoc.ui.resources.appSignIn__months__january
import tech.ghemotoc.ui.resources.appSignIn__months__july
import tech.ghemotoc.ui.resources.appSignIn__months__june
import tech.ghemotoc.ui.resources.appSignIn__months__march
import tech.ghemotoc.ui.resources.appSignIn__months__may
import tech.ghemotoc.ui.resources.appSignIn__months__november
import tech.ghemotoc.ui.resources.appSignIn__months__october
import tech.ghemotoc.ui.resources.appSignIn__months__september
import tech.ghemotoc.ui.resources.auth__signUp__birthDate__day
import tech.ghemotoc.ui.resources.auth__signUp__birthDate__month
import tech.ghemotoc.ui.resources.auth__signUp__birthDate__monthPlaceholder
import tech.ghemotoc.ui.resources.auth__signUp__birthDate__year
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText

/** January to December. */
internal val monthNames: List<StringResource> = listOf(
    Res.string.appSignIn__months__january,
    Res.string.appSignIn__months__february,
    Res.string.appSignIn__months__march,
    Res.string.appSignIn__months__april,
    Res.string.appSignIn__months__may,
    Res.string.appSignIn__months__june,
    Res.string.appSignIn__months__july,
    Res.string.appSignIn__months__august,
    Res.string.appSignIn__months__september,
    Res.string.appSignIn__months__october,
    Res.string.appSignIn__months__november,
    Res.string.appSignIn__months__december,
)

/** The narrowest row, at normal text size, where "septembrie" still fits its box. */
private val narrowestRow = GhemotocFixed.narrowestDateRow

/**
 * The three boxes, side by side where they fit and under each other where they don't.
 *
 * @param focus where the focus goes for each field.
 */
@Composable
internal fun BirthDateFields(form: JoinForm, focus: JoinFocus, onChange: (JoinField, String) -> Unit) {
    val textSize = LocalDensity.current.fontScale
    BoxWithConstraints(Modifier.fillMaxWidth()) {
        if (maxWidth >= narrowestRow * textSize) {
            Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
                DayField(form, focus, onChange, Modifier.weight(0.8f))
                MonthField(form.month, focus, onChange, Modifier.weight(1.5f))
                YearField(form, focus, onChange, Modifier.weight(1f))
            }
        } else {
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
                DayField(form, focus, onChange, Modifier)
                MonthField(form.month, focus, onChange, Modifier)
                YearField(form, focus, onChange, Modifier)
            }
        }
    }
}

/** The day, one or two digits. */
@Composable
private fun DayField(form: JoinForm, focus: JoinFocus, onChange: (JoinField, String) -> Unit, modifier: Modifier) {
    TextField(
        stringResource(Res.string.auth__signUp__birthDate__day),
        form.day,
        { onChange(JoinField.Day, it) },
        modifier,
        Modifier.focusRequester(focus.of(JoinField.Day)),
        FieldTyping(KeyboardOptions(keyboardType = KeyboardType.Number, imeAction = ImeAction.Next)),
    )
}

/** The year, four digits. */
@Composable
private fun YearField(form: JoinForm, focus: JoinFocus, onChange: (JoinField, String) -> Unit, modifier: Modifier) {
    TextField(
        stringResource(Res.string.auth__signUp__birthDate__year),
        form.year,
        { onChange(JoinField.Year, it) },
        modifier,
        Modifier.focusRequester(focus.of(JoinField.Year)),
        FieldTyping(KeyboardOptions(keyboardType = KeyboardType.Number, imeAction = ImeAction.Done)),
    )
}

/** The month, picked by name from a menu. */
@Composable
private fun MonthField(month: String, focus: JoinFocus, onChange: (JoinField, String) -> Unit, modifier: Modifier) {
    var isOpen by remember { mutableStateOf(false) }
    val label = stringResource(Res.string.auth__signUp__birthDate__month)
    val chosen = month.toIntOrNull()?.let { monthNames.getOrNull(it - 1) }
    val shown = stringResource(chosen ?: Res.string.auth__signUp__birthDate__monthPlaceholder)
    Column(modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.labelToField)) {
        FieldLabel(label)
        Box {
            // "Month" before a choice, "Month, March" after it.
            val spoken = if (chosen == null) label else "$label, $shown"
            PickField(shown, isChosen = chosen != null, spoken, Modifier.focusRequester(focus.of(JoinField.Month))) { isOpen = true }
            DropdownMenu(expanded = isOpen, onDismissRequest = { isOpen = false }) {
                monthNames.forEachIndexed { index, name ->
                    DropdownMenuItem(
                        text = { Text(stringResource(name), style = GhemotocText.long) },
                        onClick = {
                            isOpen = false
                            onChange(JoinField.Month, "${index + 1}")
                        },
                    )
                }
            }
        }
    }
}
