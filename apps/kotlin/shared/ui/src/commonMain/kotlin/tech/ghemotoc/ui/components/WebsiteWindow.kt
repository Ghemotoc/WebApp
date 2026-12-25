/*
 * A window for something that is done on the website: it opens the page, or sends its address to
 * another device (S1-E16-25; board W02, first drawn for a new space in S1-E16-24).
 * Who calls it: Spaces and Join a class.
 * What it calls next: the phone's browser and its share menu.
 */
package tech.ghemotoc.ui.components

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.ui.navigation.openSitePage
import tech.ghemotoc.ui.platform.rememberShareText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appForums__openInBrowser
import tech.ghemotoc.ui.resources.appForums__shareLink

/**
 * The window.
 *
 * @param title what the reader wanted to do.
 * @param line one sentence that says it is done on the website.
 * @param path the page there, such as "/spaces/new".
 */
@Composable
internal fun WebsiteWindow(title: String, line: String, path: String, onClose: () -> Unit) {
    val openSite = openSitePage()
    val share = rememberShareText()
    WindowPage(
        title,
        onClose,
        buttons = {
            MainButton(
                stringResource(Res.string.appForums__openInBrowser),
                {
                    onClose()
                    openSite(path)
                },
            )
            QuietButton(stringResource(Res.string.appForums__shareLink), { share(GhemotocBrand.siteUrl + path) })
        },
    ) { WindowText(line) }
}
