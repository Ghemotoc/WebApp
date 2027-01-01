/*
 * What a recipe contains and which diets it fits: two rows on the page and the window behind both
 * (S1-E16-44; board D26d of 28 Dec 2026).
 * Who calls it: RecipeForm for the rows, LayoutChapterPage for the window.
 * What it calls next: LayoutPage; a tick is saved at once.
 */
package tech.ghemotoc.ui.recipes

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.RecipeFields
import tech.ghemotoc.core.rules.RecipeDraft
import tech.ghemotoc.ui.components.CheckRow
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.RowInGroup
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__fields__containsAndDiet
import tech.ghemotoc.ui.resources.editor__footnote__done
import tech.ghemotoc.ui.resources.editor__recipe__contains
import tech.ghemotoc.ui.resources.editor__recipe__containsHint
import tech.ghemotoc.ui.resources.editor__recipe__diet
import tech.ghemotoc.ui.theme.GhemotocSpace

/** "Contains" and "Diet" with what is ticked. */
@Composable
internal fun ContainsRows(page: LayoutPage, draft: RecipeDraft) = SettingsGroup {
    val open = { page.isPickingContains = true }
    row {
        SettingRow(
            stringResource(Res.string.editor__recipe__contains),
            open,
            value = wordsInRow(draft.allergens.map { allergenName(it) }).ifEmpty { null },
        )
    }
    row {
        SettingRow(
            stringResource(Res.string.editor__recipe__diet),
            open,
            value = wordsInRow(draft.diet.map { dietName(it) }).ifEmpty { null },
        )
    }
}

/** The fourteen allergens and the three diets. */
@Composable
internal fun ContainsWindow(page: LayoutPage) {
    val draft = page.draft as? RecipeDraft ?: return
    if (!page.isPickingContains) return
    val close = { page.isPickingContains = false }
    WindowPage(
        stringResource(Res.string.appWrite__fields__containsAndDiet),
        close,
        buttons = { MainButton(stringResource(Res.string.editor__footnote__done), close) },
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.section)) {
            Column {
                SectionTitle(stringResource(Res.string.editor__recipe__contains))
                HintLine(stringResource(Res.string.editor__recipe__containsHint))
                Checks(RecipeFields.AllergensItem.entries, draft.allergens, ::allergenName) { page.change(draft.copy(allergens = it)) }
            }
            Column {
                SectionTitle(stringResource(Res.string.editor__recipe__diet))
                Checks(RecipeFields.DietItem.entries, draft.diet, ::dietName) { page.change(draft.copy(diet = it)) }
            }
        }
    }
}

/** A box to tick for each of [choices]; what is ticked keeps their order, whichever came first. */
@Composable
private fun <Value> Checks(choices: List<Value>, ticked: List<Value>, nameOf: (Value) -> StringResource, onChange: (List<Value>) -> Unit) =
    choices.forEachIndexed { index, choice ->
        RowInGroup(isLast = index == choices.lastIndex) {
            CheckRow(stringResource(nameOf(choice)), line = null, isTicked = choice in ticked) { isOn ->
                onChange(choices.filter { if (it == choice) isOn else it in ticked })
            }
        }
    }
