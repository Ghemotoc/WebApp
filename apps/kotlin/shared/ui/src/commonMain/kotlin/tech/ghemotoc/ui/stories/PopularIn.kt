/*
 * "Popular in Sweden": whose readers give Popular its order (S1-E16-116; the website's PopularInSelect,
 * MARKETS-2d; Robert, 8 Nov 2026).
 * Who calls it: Browse, under the name of the shelf; the Filter window of the whole list, for the choices.
 * What it calls next: PickLink, and whatever the screen passes as onPick.
 */
package tech.ghemotoc.ui.stories

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.clearAndSetSemantics
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickLink
import tech.ghemotoc.ui.platform.countryName
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.discovery__popularIn__everywhere
import tech.ghemotoc.ui.resources.discovery__popularIn__label
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.teamtexts.stringResource
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Everywhere first, then the countries by their names in the app's language. */
@Composable
internal fun popularPlaceChoices(countries: List<String>): List<PickChoice<String?>> {
    val language = interfaceLanguage()
    val named = countries.map { PickChoice<String?>(it, countryName(it, language)) }.sortedBy { it.name }
    return listOf(PickChoice<String?>(null, stringResource(Res.string.discovery__popularIn__everywhere))) + named
}

/**
 * The line: "Popular in" and the country as a link that opens the others.
 *
 * @param picked the country in use, or null for everywhere.
 */
@Composable
internal fun PopularInLine(countries: List<String>, picked: String?, onPick: (String?) -> Unit, modifier: Modifier = Modifier) {
    val label = stringResource(Res.string.discovery__popularIn__label)
    FlowRow(
        modifier,
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny),
        itemVerticalAlignment = Alignment.CenterVertically,
    ) {
        // The link says both words, so a screen reader hears them once.
        Text(label, Modifier.clearAndSetSemantics { }, style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
        PickLink(label, popularPlaceChoices(countries), picked, onPick)
    }
}
