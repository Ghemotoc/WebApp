/*
 * The fields of a how-to, in the order readers meet them, the safety notes before the steps
 * (S1-E16-44; boards D27 and D27b of 28 Dec 2026; the website's HowToFieldsEditor.tsx).
 * Who calls it: LayoutForm.
 * What it calls next: LayoutPage for each change; MovableRows for the lists.
 */
package tech.ghemotoc.ui.recipes

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.HowToFields
import tech.ghemotoc.core.rules.HowToDraft
import tech.ghemotoc.core.rules.LayoutLimits
import tech.ghemotoc.core.rules.MissingPart
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.editor__howTo__addMaterial
import tech.ghemotoc.ui.resources.editor__howTo__addTool
import tech.ghemotoc.ui.resources.editor__howTo__checkLine
import tech.ghemotoc.ui.resources.editor__howTo__difficulty
import tech.ghemotoc.ui.resources.editor__howTo__facts
import tech.ghemotoc.ui.resources.editor__howTo__hoursField
import tech.ghemotoc.ui.resources.editor__howTo__makes
import tech.ghemotoc.ui.resources.editor__howTo__makesHint
import tech.ghemotoc.ui.resources.editor__howTo__materials
import tech.ghemotoc.ui.resources.editor__howTo__minutesField
import tech.ghemotoc.ui.resources.editor__howTo__photo
import tech.ghemotoc.ui.resources.editor__howTo__photoHint
import tech.ghemotoc.ui.resources.editor__howTo__pickDifficulty
import tech.ghemotoc.ui.resources.editor__howTo__riskyWork
import tech.ghemotoc.ui.resources.editor__howTo__riskyWorkNote
import tech.ghemotoc.ui.resources.editor__howTo__safetyHint
import tech.ghemotoc.ui.resources.editor__howTo__safetyHintRequired
import tech.ghemotoc.ui.resources.editor__howTo__safetyNotes
import tech.ghemotoc.ui.resources.editor__howTo__storyBehindHint
import tech.ghemotoc.ui.resources.editor__howTo__tools
import tech.ghemotoc.ui.theme.GhemotocSpace

@Composable
internal fun HowToForm(page: LayoutPage, draft: HowToDraft, photos: PhotoTools, places: FormPlaces) {
    TopPhoto(photos, stringResource(Res.string.editor__howTo__photo), stringResource(Res.string.editor__howTo__photoHint))
    DifficultyAndTime(page, draft, places)
    RowsPart(
        page,
        RowList.Amounts,
        stringResource(Res.string.editor__howTo__materials),
        amountRows(page),
        listOf(AddRow(stringResource(Res.string.editor__howTo__addMaterial)) { page.addRow(RowList.Amounts) }),
        places.at(MissingPart.Materials),
    )
    RowsPart(
        page,
        RowList.Lines,
        stringResource(Res.string.editor__howTo__tools),
        draft.lines.map { RowText(it) },
        listOf(AddRow(stringResource(Res.string.editor__howTo__addTool)) { page.addRow(RowList.Lines) }),
    )
    LimitedField(
        stringResource(Res.string.editor__howTo__safetyNotes),
        draft.safetyNotes,
        LayoutLimits.SAFETY_NOTES,
        { page.change(draft.copy(safetyNotes = it)) },
        places.fieldOf(MissingPart.SafetyNotes),
        hint = stringResource(if (draft.isRisky) Res.string.editor__howTo__safetyHintRequired else Res.string.editor__howTo__safetyHint),
        minLines = LONG_TEXT_LINES,
    )
    StepsPart(page, places) { step -> step.check?.let { stringResource(Res.string.editor__howTo__checkLine, it) } }
    StoryBehindField(page, stringResource(Res.string.editor__howTo__storyBehindHint))
    LastRow {
        SwitchRow(
            stringResource(Res.string.editor__howTo__riskyWork),
            stringResource(Res.string.editor__howTo__riskyWorkNote),
            draft.isRisky,
            { page.change(draft.copy(isRisky = it)) },
        )
    }
}

@Composable
private fun DifficultyAndTime(page: LayoutPage, draft: HowToDraft, places: FormPlaces) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
        SectionTitle(stringResource(Res.string.editor__howTo__facts))
        PickBox(
            stringResource(Res.string.editor__howTo__difficulty),
            HowToFields.Difficulty.entries.map { PickChoice(it, stringResource(levelName(it))) },
            draft.difficulty,
            places.at(MissingPart.Difficulty),
            prompt = stringResource(Res.string.editor__howTo__pickDifficulty),
        ) { page.change(draft.copy(difficulty = it)) }
        FieldLine(
            {
                NumberBox(page, NumberField.Hours, stringResource(Res.string.editor__howTo__hoursField), places.fieldOf(MissingPart.Time))
            },
            { NumberBox(page, NumberField.Minutes, stringResource(Res.string.editor__howTo__minutesField)) },
        )
        LimitedField(
            stringResource(Res.string.editor__howTo__makes),
            draft.makes,
            LayoutLimits.MAKES,
            { page.change(draft.copy(makes = it)) },
            hint = stringResource(Res.string.editor__howTo__makesHint),
        )
    }
}
