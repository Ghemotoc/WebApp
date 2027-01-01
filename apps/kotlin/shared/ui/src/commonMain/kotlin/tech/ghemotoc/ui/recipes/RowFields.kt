/*
 * The fields of the row that is open: an ingredient or a material, a group's name, a step, or a tip
 * or a tool (S1-E16-44; boards D26b and D26c of 28 Dec 2026).
 * Who calls it: RowWindow.kt, in a window over the page or a panel beside it.
 * What it calls next: OpenRow, which keeps what is typed until Done.
 */
package tech.ghemotoc.ui.recipes

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.runtime.key
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.rules.LayoutLimits
import tech.ghemotoc.core.rules.recipeUnits
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__fields__notANumber
import tech.ghemotoc.ui.resources.editor__howTo__check
import tech.ghemotoc.ui.resources.editor__howTo__checkHint
import tech.ghemotoc.ui.resources.editor__howTo__item
import tech.ghemotoc.ui.resources.editor__howTo__step
import tech.ghemotoc.ui.resources.editor__howTo__tool
import tech.ghemotoc.ui.resources.editor__howTo__unit
import tech.ghemotoc.ui.resources.editor__howTo__unitHint
import tech.ghemotoc.ui.resources.editor__recipe__heading
import tech.ghemotoc.ui.resources.editor__recipe__headingHint
import tech.ghemotoc.ui.resources.editor__recipe__item
import tech.ghemotoc.ui.resources.editor__recipe__noUnit
import tech.ghemotoc.ui.resources.editor__recipe__note
import tech.ghemotoc.ui.resources.editor__recipe__quantity
import tech.ghemotoc.ui.resources.editor__recipe__quantityHint
import tech.ghemotoc.ui.resources.editor__recipe__step
import tech.ghemotoc.ui.resources.editor__recipe__stepEmpty
import tech.ghemotoc.ui.resources.editor__recipe__timer
import tech.ghemotoc.ui.resources.editor__recipe__timerHint
import tech.ghemotoc.ui.resources.editor__recipe__tip
import tech.ghemotoc.ui.resources.editor__recipe__unit
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.write.rememberFirstField

/** The lines the text of a step is high before anything is typed. */
private const val STEP_LINES = 4

/** What the open row is called: the title of its window, and the name of a field that stands alone. */
@Composable
internal fun rowTitle(row: OpenRow, isRecipe: Boolean): String {
    val number = row.index + 1
    return when (row) {
        is OpenAmount -> stringResource(if (isRecipe) Res.string.editor__recipe__item else Res.string.editor__howTo__item)
        is OpenHeading -> stringResource(Res.string.editor__recipe__heading)
        is OpenStep -> stringResource(if (isRecipe) Res.string.editor__recipe__step else Res.string.editor__howTo__step, number)
        is OpenLine -> stringResource(if (isRecipe) Res.string.editor__recipe__tip else Res.string.editor__howTo__tool, number)
    }
}

/** The fields; the cursor starts in the first one. */
@Composable
internal fun RowFields(row: OpenRow, isRecipe: Boolean, photos: PhotoTools) = key(row) {
    val first = rememberFirstField()
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
        val title = rowTitle(row, isRecipe)
        when (row) {
            is OpenAmount -> AmountFields(row, isRecipe, first)
            is OpenStep -> StepFields(row, title, isRecipe, first, photos)
            is OpenHeading -> {
                val hint = stringResource(Res.string.editor__recipe__headingHint)
                LimitedField(title, row.name, LayoutLimits.HEADING, { row.name = it }, first, hint, isLabelShown = false)
            }
            is OpenLine -> {
                val limit = if (isRecipe) LayoutLimits.TIP else LayoutLimits.TOOL
                val lines = if (isRecipe) LONG_TEXT_LINES else 1
                LimitedField(title, row.text, limit, { row.text = it }, first, minLines = lines, isLabelShown = false)
            }
        }
    }
}

@Composable
private fun AmountFields(row: OpenAmount, isRecipe: Boolean, first: Modifier) {
    FieldLine(
        {
            TextField(
                stringResource(Res.string.editor__recipe__quantity),
                row.amount,
                {
                    row.amount = it
                    row.showsProblem = false
                },
                fieldModifier = first,
                typing = FieldTyping(numberKeys(isWhole = false)),
                hint = stringResource(Res.string.editor__recipe__quantityHint),
                problem = if (row.showsProblem && row.isAmountWrong) stringResource(Res.string.appWrite__fields__notANumber) else null,
            )
        },
        { if (isRecipe) UnitPick(row) else UnitField(row) },
    )
    LimitedField(
        stringResource(if (isRecipe) Res.string.editor__recipe__item else Res.string.editor__howTo__item),
        row.item,
        LayoutLimits.ITEM,
        { row.item = it },
    )
    LimitedField(stringResource(Res.string.editor__recipe__note), row.note, LayoutLimits.ITEM, { row.note = it })
}

/** A recipe's unit, from the list; one that the writer typed on the website stays among the choices. */
@Composable
private fun UnitPick(row: OpenAmount) {
    val own = remember(row) { row.unit?.takeIf { it !in recipeUnits } }
    val choices = listOf(PickChoice<String?>(null, stringResource(Res.string.editor__recipe__noUnit))) +
        (recipeUnits + listOfNotNull(own)).map { unit -> PickChoice(unit, unitName(unit)?.let { stringResource(it) } ?: unit) }
    PickBox(stringResource(Res.string.editor__recipe__unit), choices, row.unit) { row.unit = it }
}

/** A how-to's unit, in the writer's own words. */
@Composable
private fun UnitField(row: OpenAmount) = LimitedField(
    stringResource(Res.string.editor__howTo__unit),
    row.unit.orEmpty(),
    LayoutLimits.UNIT,
    { row.unit = it },
    hint = stringResource(Res.string.editor__howTo__unitHint),
)

@Composable
private fun StepFields(row: OpenStep, title: String, isRecipe: Boolean, first: Modifier, photos: PhotoTools) {
    LimitedField(
        title,
        row.text,
        LayoutLimits.STEP,
        {
            row.text = it
            row.showsProblem = false
        },
        first,
        problem = if (row.showsProblem) stringResource(Res.string.editor__recipe__stepEmpty, row.index + 1) else null,
        minLines = STEP_LINES,
        isLabelShown = false,
    )
    if (isRecipe) {
        TextField(
            stringResource(Res.string.editor__recipe__timer),
            row.timer,
            { row.timer = it },
            typing = FieldTyping(numberKeys(isWhole = true)),
            hint = stringResource(Res.string.editor__recipe__timerHint),
        )
    } else {
        val hint = stringResource(Res.string.editor__howTo__checkHint)
        LimitedField(stringResource(Res.string.editor__howTo__check), row.check, LayoutLimits.CHECK, { row.check = it }, hint = hint)
    }
    StepPhoto(photos)
}
