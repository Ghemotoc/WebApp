/*
 * "Is someone in danger right now?": the emergency number and helplines above the reasons to report
 * (APPS-HUB-2; S1-E10-13a on the website).
 * Who calls it: ReasonsStep.
 * What it calls next: SafetyContactRepository, whose numbers come only from the database.
 * The contacts are those of the account's country, or of the connection's when signed out;
 * SafetyCountryPicker shows another country's (S1-E16-30).
 */
package tech.ghemotoc.ui.reporting

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.intl.Locale
import androidx.compose.ui.text.style.TextDecoration
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.SafetyContact
import tech.ghemotoc.ui.components.ContentCard
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.home.interfaceLanguageFor
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.safety__block__call
import tech.ghemotoc.ui.resources.safety__block__fallbackCall
import tech.ghemotoc.ui.resources.safety__block__heading
import tech.ghemotoc.ui.resources.safety__block__intro
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The address the phone dials: digits and a leading plus, without the spaces people read.
 *
 * @param phoneNumber the number as staff wrote it, such as "116 111".
 */
fun phoneAddress(phoneNumber: String): String = "tel:" + phoneNumber.filter { it.isDigit() || it == '+' }

/** The hours in the app's language; Romanian falls back to the English line. */
fun openingHoursFor(contact: SafetyContact, language: String): String? =
    if (language == "ro") contact.openingHoursRo ?: contact.openingHours else contact.openingHours

/**
 * The block.
 *
 * @param help the contacts, which are null while they load or when they couldn't be read; the line to
 *   call the local emergency number then stands on its own, so the block never waits.
 * @param onPickCountry gets the country picked under "Wrong country?".
 */
@Composable
internal fun SafetyContactsBlock(help: HelpNumbers, onPickCountry: (String) -> Unit) {
    val contacts = help.contacts
    ContentCard(color = GhemotocTokens.colors.warningBg, gap = GhemotocSpace.tiny) {
        Text(
            stringResource(Res.string.safety__block__heading),
            modifier = Modifier.semantics { heading() },
            style = GhemotocText.titleBox,
            color = GhemotocTokens.colors.warningText,
        )
        BlockLine(stringResource(Res.string.safety__block__intro))
        // Without an emergency number of this country, the local one comes first (S1-E10-24).
        if (contacts?.hasEmergencyNumber != true) BlockLine(stringResource(Res.string.safety__block__fallbackCall))
        contacts?.contacts?.forEach { ContactLine(it) }
        SafetyCountryPicker(help.country, onPickCountry)
    }
}

/** "112 · Emergency number" that dials, or a name that opens the official site. */
@Composable
private fun ContactLine(contact: SafetyContact) {
    val browser = LocalUriHandler.current
    val number = contact.phoneNumber
    val address = number?.let { phoneAddress(it) } ?: contact.link?.takeIf { it.startsWith("https://") } ?: return
    val hours = openingHoursFor(contact, interfaceLanguageFor(Locale.current.language))
    val action = if (number == null) contact.label else stringResource(Res.string.safety__block__call, contact.label, number)
    val spoken = listOfNotNull(action, hours).joinToString(". ")
    Column(
        Modifier
            .fillMaxWidth()
            // A tablet that can't dial refuses the address; the number stays on screen to read.
            .clickable { runCatching { browser.openUri(address) } }
            .semantics(mergeDescendants = true) { contentDescription = spoken }
            .heightIn(min = GhemotocSize.touch)
            .padding(vertical = GhemotocSpace.small),
        verticalArrangement = Arrangement.Center,
    ) {
        FactsText(
            metaLine(number, contact.label),
            style = GhemotocText.button.copy(textDecoration = TextDecoration.Underline),
            color = GhemotocTokens.colors.warningText,
        )
        if (hours != null) {
            Text(hours, style = GhemotocText.meta, color = GhemotocTokens.colors.warningText)
        }
    }
}

/** A plain line of the block. */
@Composable
private fun BlockLine(text: String) {
    Text(text, style = GhemotocText.body, color = GhemotocTokens.colors.warningText)
}
