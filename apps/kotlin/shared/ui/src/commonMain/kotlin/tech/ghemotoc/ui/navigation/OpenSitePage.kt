/*
 * Opens a page by its website address (S1-E16-23; its own file since S1-E16-24).
 * Who calls it: a notification, and the pages of the website that the app doesn't have, such as
 * Create a space.
 * What it calls next: routeForSitePath(), then the app's screen or the browser.
 */
package tech.ghemotoc.ui.navigation

import androidx.compose.runtime.Composable
import androidx.compose.ui.platform.LocalUriHandler
import tech.ghemotoc.core.GhemotocBrand

/** Opens a page of the website by its address: in the app when it has that page. */
@Composable
internal fun openSitePage(): (String) -> Unit {
    val navigator = LocalAppNavigator.current
    val browser = LocalUriHandler.current
    return { path ->
        val route = routeForSitePath(path)
        if (route != null) navigator.open(route) else browser.openUri(GhemotocBrand.siteUrl + path)
    }
}
