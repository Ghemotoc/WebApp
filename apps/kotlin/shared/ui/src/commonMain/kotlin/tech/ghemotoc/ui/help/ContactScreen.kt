/*
 * Contact us: the address, Ask for help (members only), and the way for authorities (S1-E16-22; board J10; stories
 * S1-E14-04 and S1-E10-09 on the website).
 * Who calls it: SettingsPartScreen.
 * What it calls next: the phone's email app or the browser. Every app store asks for a published
 * way to reach us, and the Digital Services Act (art. 11 and 12) for one for authorities and one
 * for members.
 */
package tech.ghemotoc.ui.help

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appHelp__authorities
import tech.ghemotoc.ui.resources.appHelp__reportThere
import tech.ghemotoc.ui.resources.appLinks__opens
import tech.ghemotoc.ui.resources.contact__form__email
import tech.ghemotoc.ui.resources.contact__pageName
import tech.ghemotoc.ui.resources.support__list__write
import tech.ghemotoc.ui.settings.SettingsFrame

/** The form where authorities send an order; it checks who asks. */
private const val AUTHORITIES_ADDRESS = "${GhemotocBrand.siteUrl}/report?kind=removal_order"

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun ContactScreen(modifier: Modifier) {
    val browser = LocalUriHandler.current
    val canAsk = !isVisitor()
    var isAsking by rememberSaveable { mutableStateOf(false) }
    SettingsFrame(stringResource(Res.string.contact__pageName), modifier) {
        SettingsGroup(hint = stringResource(Res.string.appHelp__reportThere)) {
            row {
                SettingRow(
                    stringResource(Res.string.contact__form__email),
                    // A phone without an email app opens nothing; the address stays on the page.
                    onOpen = { runCatching { browser.openUri("mailto:${GhemotocBrand.contactEmail}") } },
                    value = GhemotocBrand.contactEmail,
                )
            }
            if (canAsk) row { SettingRow(stringResource(Res.string.support__list__write), onOpen = { isAsking = true }) }
            row {
                SettingRow(
                    stringResource(Res.string.appHelp__authorities),
                    onOpen = { browser.openUri(AUTHORITIES_ADDRESS) },
                    line = stringResource(Res.string.appLinks__opens),
                )
            }
        }
    }
    if (isAsking) AskForHelpWindow(onClose = { isAsking = false })
}
