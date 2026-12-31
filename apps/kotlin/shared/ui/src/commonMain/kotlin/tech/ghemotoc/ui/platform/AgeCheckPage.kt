/*
 * Opens Didit's page, where the camera looks at the member's face (S1-E16-21).
 * Who calls it: AgeCheckScreen.
 * What it calls next: androidMain (a browser tab inside the app) and iosMain (Safari inside the
 * app). Both are the phone's real browser, so the camera belongs to Didit's page and the app
 * itself never asks for it.
 *
 * Afterwards the browser goes to our website's /age-check/app-return, which a phone that checks our
 * addresses opens in the app (S1-E16-12), and which otherwise sends it on to
 * tech.ghemotoc.app://age-check. The app takes both only as "ask the database now" and reads nothing else in it (Quinn, 23 Dec 2026).
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.COMPANY_RETURN_SCHEME

/**
 * What happens to the page.
 * @property onOpened it is on screen.
 * @property onClosed the member is back; whether the check worked is the database's to say.
 * @property onFailed the phone couldn't open it, for example because it has no browser.
 */
class AgeCheckPageEvents(val onOpened: () -> Unit, val onClosed: () -> Unit, val onFailed: () -> Unit)

/** The last part of the address that brings a member back from the check. */
private const val AGE_CHECK_RETURN_HOST = "age-check"

/** The website's page after the check; ageCheckReturnPath in src/config/appSigning.ts is the same. */
private const val CHECKED_AGE_CHECK_RETURN = "${GhemotocBrand.siteUrl}/age-check/app-return"

/** Whether [address], which opened the app, says "the member is back from the age check". */
fun isAgeCheckReturn(address: String): Boolean {
    val place = address.substringBefore('#').substringBefore('?').trimEnd('/')
    return place == "$COMPANY_RETURN_SCHEME://$AGE_CHECK_RETURN_HOST" || place == CHECKED_AGE_CHECK_RETURN
}

/**
 * Opens [address] once each time it changes. Draws nothing.
 *
 * @param address the page, or null while there is none to open.
 */
@Composable
expect fun AgeCheckPage(address: String?, events: AgeCheckPageEvents)
