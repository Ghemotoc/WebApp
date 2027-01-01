/*
 * What a recipe or a how-to still needs before it can be published, over its title (S1-E16-44;
 * board D26e of 28 Dec 2026; the website's MissingPartsList.tsx).
 * Who calls it: LayoutForm, after Publish was pressed too early.
 * What it calls next: FormPlaces, which brings the part into sight.
 */
package tech.ghemotoc.ui.recipes

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.relocation.BringIntoViewRequester
import androidx.compose.foundation.relocation.bringIntoViewRequester
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.rules.MissingPart
import tech.ghemotoc.ui.components.RowInGroup
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.editor__recipe__missingTitle
import tech.ghemotoc.ui.resources.editor__recipe__stepEmpty
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Where each part stands on the page, so that a tap on its line goes there. */
internal class FormPlaces {
    private val spots = MissingPart.entries.associateWith { BringIntoViewRequester() }
    private val fields = MissingPart.entries.associateWith { FocusRequester() }

    /** Marks the list or the field of [part]. */
    fun at(part: MissingPart): Modifier = Modifier.bringIntoViewRequester(spots.getValue(part))

    /** Marks the field that gets the cursor for [part]. */
    fun fieldOf(part: MissingPart): Modifier = at(part).focusRequester(fields.getValue(part))

    /** Goes to [part]: the cursor for a field to type in, else the list comes into sight. */
    suspend fun goTo(part: MissingPart) {
        spots.getValue(part).bringIntoView()
        if (part in typedParts) fields.getValue(part).requestFocus()
    }

    private companion object {
        val typedParts = setOf(MissingPart.Serves, MissingPart.Time, MissingPart.SafetyNotes)
    }
}

/** The card; it goes as soon as nothing is missing any more. */
@Composable
internal fun MissingCard(page: LayoutPage, places: FormPlaces) {
    val missing = page.draft.missing
    val emptySteps = page.draft.emptySteps
    if (page.refusals == 0 || missing.isEmpty() && emptySteps.isEmpty()) return
    val colors = GhemotocTokens.colors
    val scope = rememberCoroutineScope()
    val lines = missing.map { part ->
        MissingLine(stringResource(missingName(part, page.isRecipe))) { scope.launch { places.goTo(part) } }
    } + emptySteps.map { number ->
        MissingLine(stringResource(Res.string.editor__recipe__stepEmpty, number)) { page.openRow(RowList.Steps, number - 1) }
    }
    Column(
        Modifier.fillMaxWidth()
            .background(colors.cardYellow, RoundedCornerShape(GhemotocRadii.card))
            .padding(horizontal = GhemotocSpace.cardInside)
            .padding(top = GhemotocSpace.medium, bottom = GhemotocSpace.tiny)
            // Publish didn't work: that is worth interrupting for.
            .semantics { liveRegion = LiveRegionMode.Assertive },
    ) {
        Text(
            stringResource(Res.string.editor__recipe__missingTitle),
            Modifier.semantics { heading() },
            style = GhemotocText.titleBox,
            color = colors.onCard,
        )
        lines.forEachIndexed { index, line ->
            RowInGroup(isLast = index == lines.lastIndex) { SettingRow(line.words, line.onOpen, color = colors.onCard) }
        }
    }
}

/** A line of the card. */
private class MissingLine(val words: String, val onOpen: () -> Unit)
