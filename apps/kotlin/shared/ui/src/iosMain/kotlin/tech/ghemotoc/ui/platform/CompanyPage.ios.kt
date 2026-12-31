/*
 * Google's or Apple's sign-in page on an iPhone or iPad, in Apple's own sign-in sheet
 * (APPS-SOCIAL-1).
 * Who calls it: SignInScreen, through the expect function in commonMain.
 * What it calls next: ASWebAuthenticationSession. It hands the return address only to the app that
 * opened the sheet, so the app needs no address scheme in Info.plist. Once the Apple Team ID is set,
 * the return address is one on our website, which iOS checks as well (S1-E16-12).
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.uikit.LocalUIViewController
import platform.AuthenticationServices.ASWebAuthenticationPresentationContextProvidingProtocol
import platform.AuthenticationServices.ASWebAuthenticationSession
import platform.AuthenticationServices.ASWebAuthenticationSessionCallback
import platform.Foundation.NSURL
import platform.UIKit.UIViewController
import platform.UIKit.UIWindow
import platform.darwin.NSObject
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.CHECKED_RETURN_PATH
import tech.ghemotoc.data.COMPANY_RETURN_SCHEME
import tech.ghemotoc.data.isReturnChecked

/** Tells the sheet which window it belongs to; an iPad can have two. */
private class SheetPlace(private val screen: UIViewController) :
    NSObject(),
    ASWebAuthenticationPresentationContextProvidingProtocol {
    override fun presentationAnchorForWebAuthenticationSession(session: ASWebAuthenticationSession): UIWindow =
        screen.view.window ?: UIWindow()
}

/** Holds the open sheet and its place: iOS closes a sheet nobody holds on to. */
private class SheetHolder(screen: UIViewController) {
    private val place = SheetPlace(screen)
    private var sheet: ASWebAuthenticationSession? = null

    /** Opens the sheet. @return false when iOS refuses. */
    fun open(address: NSURL, onClosed: (String?) -> Unit): Boolean {
        val newSheet = ASWebAuthenticationSession(address, wayBack()) { returnAddress, _ ->
            // iOS also gives a reason when there is no address; closing the sheet is the only common one.
            sheet = null
            onClosed(returnAddress?.absoluteString)
        }
        newSheet.presentationContextProvider = place
        sheet = newSheet
        return newSheet.start()
    }
}

/** The address the sheet waits for; the same one companyPage() put in the page's own address. */
private fun wayBack(): ASWebAuthenticationSessionCallback =
    if (isReturnChecked()) {
        ASWebAuthenticationSessionCallback.callbackWithHTTPSHost(GhemotocBrand.siteDomain, CHECKED_RETURN_PATH)
    } else {
        ASWebAuthenticationSessionCallback.callbackWithCustomScheme(COMPANY_RETURN_SCHEME)
    }

/** Apple's sign-in sheet. */
@Composable
actual fun CompanyPage(address: String?, events: CompanyPageEvents) {
    val screen = LocalUIViewController.current
    val holder = remember(screen) { SheetHolder(screen) }
    LaunchedEffect(address) {
        val page = address?.let { NSURL.URLWithString(it) } ?: return@LaunchedEffect
        if (holder.open(page, events::pageClosed)) events.pageOpened() else events.pageFailed()
    }
}
