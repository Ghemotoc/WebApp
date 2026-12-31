/*
 * The page of a recipe or a how-to: what is missing, the title and the fields (S1-E16-44; boards
 * D26 to D27b of 28 Dec 2026).
 * Who calls it: LayoutChapterPage, inside the editor's frame.
 * What it calls next: RecipeForm or HowToForm.
 */
package tech.ghemotoc.ui.recipes

import androidx.compose.foundation.rememberScrollState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.rules.HowToDraft
import tech.ghemotoc.core.rules.LayoutLimits
import tech.ghemotoc.core.rules.MissingPart
import tech.ghemotoc.core.rules.RecipeDraft
import tech.ghemotoc.core.rules.RecipeTextWords
import tech.ghemotoc.core.rules.StepRow
import tech.ghemotoc.core.rules.amountLine
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.editor__pictureDialog__fileLabel
import tech.ghemotoc.ui.resources.editor__recipe__addStep
import tech.ghemotoc.ui.resources.editor__recipe__fromText
import tech.ghemotoc.ui.resources.editor__recipe__step
import tech.ghemotoc.ui.resources.editor__recipe__steps
import tech.ghemotoc.ui.resources.editor__recipe__storyBehind
import tech.ghemotoc.ui.resources.editor__titlePromptHowTo
import tech.ghemotoc.ui.resources.editor__titlePromptRecipe
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.write.EditorColumn
import tech.ghemotoc.ui.write.TitleField

/**
 * The page.
 *
 * @param note what needs the writer, over the title, and where the chapter stands.
 */
@Composable
internal fun LayoutForm(page: LayoutPage, photos: PhotoTools, modifier: Modifier, note: @Composable () -> Unit) {
    val scroll = rememberScrollState()
    val places = remember(page) { FormPlaces() }
    // Publish was refused: the card that says why stands at the top.
    LaunchedEffect(page.refusals) { if (page.refusals > 0) scroll.animateScrollTo(0) }
    EditorColumn(modifier, scroll = scroll, margin = GhemotocSpace.pageMargin) {
        note()
        MissingCard(page, places)
        TitleField(
            page.title,
            stringResource(if (page.isRecipe) Res.string.editor__titlePromptRecipe else Res.string.editor__titlePromptHowTo),
            page::typeTitle,
        )
        when (val draft = page.draft) {
            is RecipeDraft -> RecipeForm(page, draft, photos, places)
            is HowToDraft -> HowToForm(page, draft, photos, places)
        }
    }
}

/** The steps, which both have. @param lineOf the small line under a step: its timer or what to check. */
@Composable
internal fun StepsPart(page: LayoutPage, places: FormPlaces, lineOf: @Composable (StepRow) -> String?) {
    val steps = page.draft.steps
    val picture = stringResource(Res.string.editor__pictureDialog__fileLabel)
    RowsPart(
        page,
        RowList.Steps,
        stringResource(Res.string.editor__recipe__steps),
        steps.mapIndexed { index, step ->
            val words = if (step.text.isBlank()) stringResource(Res.string.editor__recipe__step, index + 1) else "${index + 1}. ${step.text}"
            RowText(words, metaLine(lineOf(step), picture.takeIf { step.photo != null }).ifEmpty { null })
        },
        listOf(AddRow(stringResource(Res.string.editor__recipe__addStep)) { page.addRow(RowList.Steps) }),
        places.at(MissingPart.Steps),
        note = if (page.isFromText) stringResource(Res.string.editor__recipe__fromText) else null,
    )
}

/** The rows of the ingredients or the materials: "150 g plain flour, sifted". */
@Composable
internal fun amountRows(page: LayoutPage): List<RowText> {
    val words = page.textWords
    val unitWord: (String) -> String = if (words is RecipeTextWords) words.unit else ({ it })
    return page.draft.amounts.map { row ->
        val heading = row.heading
        if (heading != null) return@map RowText(heading, isHeading = true)
        val amount = amountLine(row.copy(note = null), words.language, unitWord)
        RowText(listOfNotNull(amount.ifEmpty { null }, row.note).joinToString(", "))
    }
}

/** The story behind the dish or the piece, a field of a few paragraphs. */
@Composable
internal fun StoryBehindField(page: LayoutPage, hint: String) = LimitedField(
    stringResource(Res.string.editor__recipe__storyBehind),
    page.draft.storyBehind,
    LayoutLimits.STORY_BEHIND,
    { page.change(page.draft.with(storyBehind = it)) },
    hint = hint,
    minLines = LONG_TEXT_LINES,
)
