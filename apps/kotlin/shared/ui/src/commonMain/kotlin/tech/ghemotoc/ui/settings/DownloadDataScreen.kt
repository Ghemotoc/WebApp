/*
 * Settings › Download data: what the copy holds and where it is made (S1-E16-22; board J13; story
 * S1-E13-02, GDPR art. 15 and 20).
 * Who calls it: SettingsPartScreen, Delete account and the closing page.
 * What it calls next: the website, because the ZIP is put together in the browser: the app would
 * need a second copy of that code, with every way it could differ.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.platform.rememberShareText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLinks__open
import tech.ghemotoc.ui.resources.appLinks__share
import tech.ghemotoc.ui.resources.appSettings__downloadLine
import tech.ghemotoc.ui.resources.dataExport__settings__heading
import tech.ghemotoc.ui.resources.dataExport__settings__includesLabel
import tech.ghemotoc.ui.resources.dataExport__settings__includes__account
import tech.ghemotoc.ui.resources.dataExport__settings__includes__comments
import tech.ghemotoc.ui.resources.dataExport__settings__includes__library
import tech.ghemotoc.ui.resources.dataExport__settings__includes__messages
import tech.ghemotoc.ui.resources.dataExport__settings__includes__settings
import tech.ghemotoc.ui.resources.dataExport__settings__includes__stories
import tech.ghemotoc.ui.signin.PageText

/** Settings › Data and downloads on the website. */
private const val DOWNLOAD_ADDRESS = "${GhemotocBrand.siteUrl}/settings#download-my-data"

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun DownloadDataScreen(modifier: Modifier) {
    val browser = LocalUriHandler.current
    val share = rememberShareText()
    SettingsFrame(stringResource(Res.string.dataExport__settings__heading), modifier) {
        PageText(stringResource(Res.string.appSettings__downloadLine))
        SettingsGroup(stringResource(Res.string.dataExport__settings__includesLabel)) {
            whatIsInIt.forEach { line -> row { SettingRow(stringResource(line), onOpen = null) } }
        }
        ButtonGroup {
            MainButton(stringResource(Res.string.appLinks__open), onClick = { browser.openUri(DOWNLOAD_ADDRESS) })
            QuietButton(stringResource(Res.string.appLinks__share), onClick = { share(DOWNLOAD_ADDRESS) })
        }
    }
}

/** What the ZIP holds, in the website's words. */
private val whatIsInIt: List<StringResource> = listOf(
    Res.string.dataExport__settings__includes__stories,
    Res.string.dataExport__settings__includes__comments,
    Res.string.dataExport__settings__includes__messages,
    Res.string.dataExport__settings__includes__library,
    Res.string.dataExport__settings__includes__account,
    Res.string.dataExport__settings__includes__settings,
)

/** The same as a window, from a page where leaving would lose the place: closing an account. */
@Composable
internal fun DownloadDataWindow(onClose: () -> Unit) = WebsiteWindow(
    stringResource(Res.string.dataExport__settings__heading),
    stringResource(Res.string.appSettings__downloadLine),
    DOWNLOAD_ADDRESS,
    onClose,
)
