/*
 * "This part is on the website": a window with the way there (S1-E16-22; board W05).
 * Who calls it: Settings, for the few pages the apps don't have, such as reports and decisions.
 * What it calls next: the browser, or the phone's share sheet for reading it on a computer.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.runtime.Composable
import androidx.compose.ui.platform.LocalUriHandler
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.platform.rememberShareText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLinks__open
import tech.ghemotoc.ui.resources.appLinks__share

/**
 * The window.
 *
 * @param title the page's name.
 * @param line what the page is for.
 * @param address where it is.
 */
@Composable
internal fun WebsiteWindow(title: String, line: String, address: String, onClose: () -> Unit) {
    val browser = LocalUriHandler.current
    val share = rememberShareText()
    WindowPage(
        title,
        onClose,
        buttons = {
            MainButton(
                stringResource(Res.string.appLinks__open),
                onClick = {
                    onClose()
                    browser.openUri(address)
                },
            )
            QuietButton(stringResource(Res.string.appLinks__share), onClick = { share(address) })
        },
    ) { WindowText(line) }
}
