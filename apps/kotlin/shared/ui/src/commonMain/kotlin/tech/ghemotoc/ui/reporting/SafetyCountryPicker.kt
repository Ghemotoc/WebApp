/*
 * "Wrong country?": the help numbers of another country (S1-E16-30; S1-E10-13a on the website), for
 * someone who travels, or whose connection goes through another country.
 * Who calls it: SafetyContactsBlock.
 * What it calls next: the phone's own country names; the choice goes to ReportViewModel.
 */
package tech.ghemotoc.ui.reporting

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.clearAndSetSemantics
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.coveredCountries
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickField
import tech.ghemotoc.ui.components.PickMenu
import tech.ghemotoc.ui.platform.alphabetOf
import tech.ghemotoc.ui.platform.countryName
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.safety__block__chooseCountry
import tech.ghemotoc.ui.resources.safety__block__notYourCountry
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The covered countries to pick from: Romania first, the rest by name.
 *
 * @param language the app's language, whose names and alphabet count.
 */
fun countryChoices(language: String): List<PickChoice<String>> {
    val choices = coveredCountries.map { PickChoice(it, countryName(it, language)) }
    return choices.take(1) + choices.drop(1).sortedWith(compareBy(alphabetOf(language)) { it.name })
}

/**
 * The question and its list.
 *
 * @param chosen the country whose numbers show, or null when they are of no country.
 * @param onPick gets the two-letter code of the country picked.
 */
@Composable
internal fun SafetyCountryPicker(chosen: String?, onPick: (String) -> Unit) {
    var isOpen by remember { mutableStateOf(false) }
    val language = interfaceLanguage()
    val choices = remember(language) { countryChoices(language) }
    val question = stringResource(Res.string.safety__block__notYourCountry)
    val shown = choices.firstOrNull { it.value == chosen }?.name
        ?: stringResource(Res.string.safety__block__chooseCountry)
    Column(Modifier.padding(top = GhemotocSpace.small), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
        // The field says the question too, so a screen reader hears it once.
        Text(
            question,
            Modifier.clearAndSetSemantics { },
            style = GhemotocText.label,
            color = GhemotocTokens.colors.warningText,
        )
        Box {
            PickField(shown, isChosen = chosen != null, spokenName = "$question $shown") { isOpen = true }
            PickMenu(isOpen, choices, chosen, onPick, onClose = { isOpen = false })
        }
    }
}
