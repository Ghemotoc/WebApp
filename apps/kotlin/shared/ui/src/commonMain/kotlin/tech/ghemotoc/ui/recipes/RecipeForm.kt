/*
 * The fields of a recipe, in the order readers meet them (S1-E16-44; boards D26 and D26e of
 * 28 Dec 2026; the website's RecipeFieldsEditor.tsx).
 * Who calls it: LayoutForm.
 * What it calls next: LayoutPage for each change; MovableRows for the lists.
 */
package tech.ghemotoc.ui.recipes

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.rules.LayoutLimits
import tech.ghemotoc.core.rules.MissingPart
import tech.ghemotoc.core.rules.RecipeDraft
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.reader.minutesText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__fields__notANumber
import tech.ghemotoc.ui.resources.appWrite__fields__timerLine
import tech.ghemotoc.ui.resources.editor__recipe__addHeading
import tech.ghemotoc.ui.resources.editor__recipe__addIngredient
import tech.ghemotoc.ui.resources.editor__recipe__addTip
import tech.ghemotoc.ui.resources.editor__recipe__cook
import tech.ghemotoc.ui.resources.editor__recipe__facts
import tech.ghemotoc.ui.resources.editor__recipe__ingredients
import tech.ghemotoc.ui.resources.editor__recipe__minutesHint
import tech.ghemotoc.ui.resources.editor__recipe__photo
import tech.ghemotoc.ui.resources.editor__recipe__photoHint
import tech.ghemotoc.ui.resources.editor__recipe__prep
import tech.ghemotoc.ui.resources.editor__recipe__rest
import tech.ghemotoc.ui.resources.editor__recipe__servesAmount
import tech.ghemotoc.ui.resources.editor__recipe__servesUnit
import tech.ghemotoc.ui.resources.editor__recipe__servesUnitHint
import tech.ghemotoc.ui.resources.editor__recipe__storyBehindHint
import tech.ghemotoc.ui.resources.editor__recipe__tips
import tech.ghemotoc.ui.resources.editor__recipe__total
import tech.ghemotoc.ui.theme.GhemotocSpace

@Composable
internal fun RecipeForm(page: LayoutPage, draft: RecipeDraft, photos: PhotoTools, places: FormPlaces) {
    TopPhoto(photos, stringResource(Res.string.editor__recipe__photo), stringResource(Res.string.editor__recipe__photoHint))
    ServesAndTimes(page, draft, places)
    RowsPart(
        page,
        RowList.Amounts,
        stringResource(Res.string.editor__recipe__ingredients),
        amountRows(page),
        listOf(
            AddRow(stringResource(Res.string.editor__recipe__addIngredient)) { page.addRow(RowList.Amounts) },
            AddRow(stringResource(Res.string.editor__recipe__addHeading)) { page.addRow(RowList.Amounts, isHeading = true) },
        ),
        places.at(MissingPart.Ingredients),
    )
    StepsPart(page, places) { step ->
        step.timerMinutes?.let { stringResource(Res.string.appWrite__fields__timerLine, minutesText(it)) }
    }
    RowsPart(
        page,
        RowList.Lines,
        stringResource(Res.string.editor__recipe__tips),
        draft.lines.map { RowText(it) },
        listOf(AddRow(stringResource(Res.string.editor__recipe__addTip)) { page.addRow(RowList.Lines) }),
    )
    StoryBehindField(page, stringResource(Res.string.editor__recipe__storyBehindHint))
    ContainsRows(page, draft)
}

/** How many it serves, its three times and what they add up to. */
@Composable
private fun ServesAndTimes(page: LayoutPage, draft: RecipeDraft, places: FormPlaces) {
    val minutes = stringResource(Res.string.editor__recipe__minutesHint)
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
        SectionTitle(stringResource(Res.string.editor__recipe__facts))
        FieldLine(
            {
                NumberBox(
                    page,
                    NumberField.Serves,
                    stringResource(Res.string.editor__recipe__servesAmount),
                    places.fieldOf(MissingPart.Serves),
                    problem = if (page.isServesWrong) stringResource(Res.string.appWrite__fields__notANumber) else null,
                )
            },
            {
                LimitedField(
                    stringResource(Res.string.editor__recipe__servesUnit),
                    draft.servesUnit,
                    LayoutLimits.SERVING_WORD,
                    { page.change(draft.copy(servesUnit = it)) },
                    hint = stringResource(Res.string.editor__recipe__servesUnitHint),
                )
            },
        )
        FieldLine(
            {
                val field = places.fieldOf(MissingPart.Time)
                NumberBox(page, NumberField.Prep, stringResource(Res.string.editor__recipe__prep), field, minutes)
            },
            { NumberBox(page, NumberField.Cook, stringResource(Res.string.editor__recipe__cook), hint = minutes) },
            { NumberBox(page, NumberField.Rest, stringResource(Res.string.editor__recipe__rest), hint = minutes) },
        )
        draft.totalMinutes?.let { HintLine(stringResource(Res.string.editor__recipe__total, minutesText(it))) }
    }
}
