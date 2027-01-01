/*
 * One number or short text of a chapter's plan: the word target, the sort value, the date in the
 * story and the place (S1-E16-41).
 * Who calls it: ChapterPlanWindow.
 * What it calls next: ChapterPlanModel.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.KeyboardType
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ChapterPlanFields
import tech.ghemotoc.data.PlanChange
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.atlas__chapterPlan__location
import tech.ghemotoc.ui.resources.atlas__chapterPlan__wordTarget
import tech.ghemotoc.ui.resources.atlas__chapterPlan__wordTargetInvalid
import tech.ghemotoc.ui.resources.atlas__chapterPlan__worldDate
import tech.ghemotoc.ui.resources.atlas__chapterPlan__worldDateHint
import tech.ghemotoc.ui.resources.atlas__chapterPlan__worldSort
import tech.ghemotoc.ui.resources.atlas__chapterPlan__worldSortHint
import tech.ghemotoc.ui.resources.atlas__chapterPlan__worldSortInvalid
import tech.ghemotoc.ui.resources.atlas__characters__details__save

/**
 * A value with a window of its own.
 *
 * @property hint how it is used, or null when its name says enough.
 * @property invalid what to fix, for a number.
 * @property longest how many letters it takes (the database's limits).
 * @property isDetail true when its row stands under "More details".
 */
internal enum class PlanValue(
    val label: StringResource,
    val hint: StringResource?,
    val invalid: StringResource?,
    val keyboard: KeyboardType,
    val longest: Int,
    val isDetail: Boolean,
) {
    WordTarget(
        Res.string.atlas__chapterPlan__wordTarget,
        hint = null,
        Res.string.atlas__chapterPlan__wordTargetInvalid,
        KeyboardType.Number,
        longest = 9,
        isDetail = false,
    ),
    WorldSort(
        Res.string.atlas__chapterPlan__worldSort,
        Res.string.atlas__chapterPlan__worldSortHint,
        Res.string.atlas__chapterPlan__worldSortInvalid,
        KeyboardType.Decimal,
        longest = 20,
        isDetail = false,
    ),
    WorldDate(
        Res.string.atlas__chapterPlan__worldDate,
        Res.string.atlas__chapterPlan__worldDateHint,
        invalid = null,
        KeyboardType.Text,
        longest = 80,
        isDetail = true,
    ),
    Location(Res.string.atlas__chapterPlan__location, hint = null, invalid = null, KeyboardType.Text, longest = 200, isDetail = true),
}

/** What the field starts with. */
private fun PlanValue.startIn(fields: ChapterPlanFields): String = when (this) {
    PlanValue.WordTarget -> fields.wordTarget?.toString().orEmpty()
    PlanValue.WorldSort -> fields.worldSort?.let(::sortValueText).orEmpty()
    PlanValue.WorldDate -> fields.worldDate
    PlanValue.Location -> fields.location
}

/** Saves [typed]; an empty field clears the value. @return false when it isn't a number it can take. */
private fun ChapterPlanModel.saveValue(value: PlanValue, typed: String): Boolean {
    val text = typed.trim()
    when (value) {
        PlanValue.WordTarget -> {
            val words = wordTargetFrom(text)
            if (words == null && text.isNotEmpty()) return false
            change(PlanChange.WordTarget(words)) { copy(wordTarget = words) }
        }
        PlanValue.WorldSort -> {
            val number = sortValueFrom(text)
            if (number == null && text.isNotEmpty()) return false
            change(PlanChange.WorldSort(number)) { copy(worldSort = number) }
        }
        PlanValue.WorldDate -> change(PlanChange.WorldDate(text)) { copy(worldDate = text) }
        PlanValue.Location -> change(PlanChange.Location(text)) { copy(location = text) }
    }
    return true
}

/** The window. @param onBack back to the row it was opened from, saved or not. */
@Composable
internal fun PlanValueWindow(value: PlanValue, fields: ChapterPlanFields, model: ChapterPlanModel, onClose: () -> Unit, onBack: () -> Unit) {
    var typed by rememberSaveable(value) { mutableStateOf(value.startIn(fields)) }
    var isWrong by rememberSaveable(value) { mutableStateOf(false) }
    val focus = remember { FocusRequester() }
    val save: () -> Unit = {
        isWrong = !model.saveValue(value, typed)
        if (isWrong) focus.requestFocus() else onBack()
    }
    WindowPage(
        stringResource(value.label),
        onClose,
        onBack,
        buttons = { MainButton(stringResource(Res.string.atlas__characters__details__save), save) },
    ) {
        TextField(
            stringResource(value.label),
            typed,
            onValueChange = {
                typed = it.take(value.longest)
                isWrong = false
            },
            fieldModifier = Modifier.focusRequester(focus),
            typing = FieldTyping(KeyboardOptions(KeyboardCapitalization.Sentences, keyboardType = value.keyboard, imeAction = ImeAction.Done), save),
            problem = value.invalid?.takeIf { isWrong }?.let { stringResource(it) },
            hint = value.hint?.let { stringResource(it) },
        )
    }
}

/** Why the last pick didn't save. */
@Composable
internal fun PlanProblem(words: String) = ProblemLine(words)
