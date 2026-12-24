/*
 * The date of birth as Day, Month and Year (APPS-3f; board H01). Boxes instead of a calendar:
 * nobody should scroll back thirty years to find their birthday.
 * Who calls it: JoinPage.
 * What it calls next: the shared field, and the shared menu for the months.
 */
package tech.ghemotoc.ui.signin

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.text.KeyboardOptions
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
import tech.ghemotoc.ui.components.FieldBox
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickField
import tech.ghemotoc.ui.components.PickMenu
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

/** How the boxes share the row: the longest month name fits, and four digits. */
private const val DAY_SHARE = 0.8f
private const val MONTH_SHARE = 1.9f
private const val YEAR_SHARE = 1f

/**
 * The three boxes, side by side where they fit and under each other where they don't. Their names
 * stand in the empty boxes; screen readers say them always.
 *
 * @param focus where the focus goes for each field.
 * @param problem what is wrong with the date, or null; the words stand under the boxes.
 */
@Composable
internal fun BirthDateFields(form: JoinForm, focus: JoinFocus, problem: String?, onChange: (JoinField, String) -> Unit) {
    val textSize = LocalDensity.current.fontScale
    val day: @Composable (Modifier) -> Unit = {
        NumberBox(JoinField.Day, Res.string.auth__signUp__birthDate__day, form.day, focus, problem, onChange, it)
    }
    val month: @Composable (Modifier) -> Unit = { MonthBox(form.month, focus, problem, onChange, it) }
    val year: @Composable (Modifier) -> Unit = {
        NumberBox(JoinField.Year, Res.string.auth__signUp__birthDate__year, form.year, focus, problem, onChange, it)
    }
    BoxWithConstraints(Modifier.fillMaxWidth()) {
        if (maxWidth >= narrowestRow * textSize) {
            Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
                day(Modifier.weight(DAY_SHARE))
                month(Modifier.weight(MONTH_SHARE))
                year(Modifier.weight(YEAR_SHARE))
            }
        } else {
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
                day(Modifier)
                month(Modifier)
                year(Modifier)
            }
        }
    }
}

/** The day or the year. */
@Composable
private fun NumberBox(
    field: JoinField,
    name: StringResource,
    value: String,
    focus: JoinFocus,
    problem: String?,
    onChange: (JoinField, String) -> Unit,
    modifier: Modifier,
) {
    val isLast = field == JoinField.Year
    FieldBox(
        value,
        { onChange(field, it) },
        stringResource(name),
        modifier.focusRequester(focus.of(field)),
        FieldTyping(KeyboardOptions(keyboardType = KeyboardType.Number, imeAction = if (isLast) ImeAction.Done else ImeAction.Next)),
        problem = problem,
        placeholder = stringResource(name),
    )
}

/** The month, picked by name from a menu. */
@Composable
private fun MonthBox(
    month: String,
    focus: JoinFocus,
    problem: String?,
    onChange: (JoinField, String) -> Unit,
    modifier: Modifier,
) {
    var isOpen by remember { mutableStateOf(false) }
    val name = stringResource(Res.string.auth__signUp__birthDate__month)
    val chosen = month.toIntOrNull()?.takeIf { it in 1..monthNames.size }
    val shown = stringResource(chosen?.let { monthNames[it - 1] } ?: Res.string.auth__signUp__birthDate__monthPlaceholder)
    Box(modifier) {
        // "Month" before a choice, "Month, March" after it.
        val spoken = if (chosen == null) name else "$name, $shown"
        PickField(
            shown,
            isChosen = chosen != null,
            spoken,
            Modifier.focusRequester(focus.of(JoinField.Month)),
            problem,
        ) { isOpen = true }
        val choices = monthNames.mapIndexed { index, monthName -> PickChoice(index + 1, stringResource(monthName)) }
        PickMenu(isOpen, choices, chosen, { onChange(JoinField.Month, "$it") }, onClose = { isOpen = false })
    }
}
