/*
 * The category of a relationship with its color, and the window that gives the category another color
 * (S1-E16-113; CategoryDot.tsx and CategoryColoursFold.tsx on the website, CALM-9).
 * Who calls it: CharacterPage.
 * What it calls next: categoryOf() and swatchOf() in AtlasRules; AtlasChangeRepository.colorCategory().
 *
 * The color never stands alone: the category's name is beside it (WCAG 2.2, 1.4.1).
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.Dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AtlasCast
import tech.ghemotoc.data.relationshipSwatches
import tech.ghemotoc.data.swatchOf
import tech.ghemotoc.ui.components.ChoiceRows
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.atlas__connections__categories__allies
import tech.ghemotoc.ui.resources.atlas__connections__categories__conflict
import tech.ghemotoc.ui.resources.atlas__connections__categories__family
import tech.ghemotoc.ui.resources.atlas__connections__categories__lineage
import tech.ghemotoc.ui.resources.atlas__connections__categories__love
import tech.ghemotoc.ui.resources.atlas__connections__categories__other
import tech.ghemotoc.ui.resources.atlas__connections__map__colourFailed
import tech.ghemotoc.ui.resources.atlas__connections__map__colourFor
import tech.ghemotoc.ui.resources.atlas__connections__map__coloursIntro
import tech.ghemotoc.ui.resources.atlas__connections__map__swatches__aqua
import tech.ghemotoc.ui.resources.atlas__connections__map__swatches__blue
import tech.ghemotoc.ui.resources.atlas__connections__map__swatches__green
import tech.ghemotoc.ui.resources.atlas__connections__map__swatches__orange
import tech.ghemotoc.ui.resources.atlas__connections__map__swatches__pink
import tech.ghemotoc.ui.resources.atlas__connections__map__swatches__red
import tech.ghemotoc.ui.resources.atlas__connections__map__swatches__violet
import tech.ghemotoc.ui.resources.atlas__connections__map__swatches__yellow
import tech.ghemotoc.ui.resources.atlas__readers__characters__done
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** "Family" after its dot. @param picked the colors the writer picked, by category. */
@Composable
internal fun CategoryLine(category: String, picked: Map<String, String>) = Row(
    horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
    verticalAlignment = Alignment.CenterVertically,
) {
    SwatchDot(swatchOf(category, picked), GhemotocSpace.medium)
    Text(stringResource(categoryName(category)), style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
}

/** "Color for Family". */
@Composable
internal fun colorWords(category: String): String =
    stringResource(Res.string.atlas__connections__map__colourFor, stringResource(categoryName(category)))

/** The eight colors with their names; a pick saves at once, as on the website. */
@Composable
internal fun CategoryColorWindow(category: String, cast: AtlasCast, model: AtlasPageModel<CharacterContent>, onClose: () -> Unit) {
    val changes = LocalGhemotocBackend.current.atlasChanges
    val saving by model.saving.collectAsStateWithLifecycle()
    WindowPage(
        colorWords(category),
        onClose,
        buttons = { MainButton(stringResource(Res.string.atlas__readers__characters__done), onClose) },
        problem = failureWords(saving.failure, Res.string.atlas__connections__map__colourFailed),
    ) {
        WindowText(stringResource(Res.string.atlas__connections__map__coloursIntro))
        ChoiceRows(
            relationshipSwatches,
            picked = swatchOf(category, cast.categoryColors),
            nameOf = { stringResource(swatchName(it)) },
            sampleOf = { SwatchDot(it, GhemotocSize.pickMark) },
        ) { swatch -> model.save({ changes.colorCategory(cast.story.slug, category, swatch) }) }
    }
}

/** A round spot of the color; the words beside it say which one. */
@Composable
private fun SwatchDot(swatch: String, size: Dp) = Box(Modifier.size(size).background(swatchColor(swatch), CircleShape))

/** The color by day or at night. */
@Composable
private fun swatchColor(swatch: String): Color {
    val colors = GhemotocTokens.colors
    return when (swatch) {
        "blue" -> colors.atlasSwatchBlue
        "pink" -> colors.atlasSwatchPink
        "yellow" -> colors.atlasSwatchYellow
        "aqua" -> colors.atlasSwatchAqua
        "orange" -> colors.atlasSwatchOrange
        "violet" -> colors.atlasSwatchViolet
        "green" -> colors.atlasSwatchGreen
        else -> colors.atlasSwatchRed
    }
}

private fun swatchName(swatch: String): StringResource = when (swatch) {
    "blue" -> Res.string.atlas__connections__map__swatches__blue
    "pink" -> Res.string.atlas__connections__map__swatches__pink
    "yellow" -> Res.string.atlas__connections__map__swatches__yellow
    "aqua" -> Res.string.atlas__connections__map__swatches__aqua
    "orange" -> Res.string.atlas__connections__map__swatches__orange
    "violet" -> Res.string.atlas__connections__map__swatches__violet
    "green" -> Res.string.atlas__connections__map__swatches__green
    else -> Res.string.atlas__connections__map__swatches__red
}

private fun categoryName(category: String): StringResource = when (category) {
    "family" -> Res.string.atlas__connections__categories__family
    "love" -> Res.string.atlas__connections__categories__love
    "lineage" -> Res.string.atlas__connections__categories__lineage
    "allies" -> Res.string.atlas__connections__categories__allies
    "conflict" -> Res.string.atlas__connections__categories__conflict
    else -> Res.string.atlas__connections__categories__other
}
