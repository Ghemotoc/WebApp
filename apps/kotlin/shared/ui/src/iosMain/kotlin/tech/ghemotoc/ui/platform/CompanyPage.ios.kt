/*
 * Google's or Apple's sign-in page on an iPhone or iPad, in Apple's own sign-in sheet
 * (APPS-SOCIAL-1).
 * Who calls it: SignInScreen, through the expect function in commonMain.
 * What it calls next: ASWebAuthenticationSession. It hands the return address only to the app that
 * opened the sheet, so the app needs no address scheme in Info.plist.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.uikit.LocalUIViewController
import platform.AuthenticationServices.ASWebAuthenticationPresentationContextProvidingProtocol
import platform.AuthenticationServices.ASWebAuthenticationSession
import platform.Foundation.NSURL
import platform.UIKit.UIViewController
import platform.UIKit.UIWindow
import platform.darwin.NSObject
import tech.ghemotoc.data.COMPANY_RETURN_SCHEME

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
        val newSheet = ASWebAuthenticationSession(address, COMPANY_RETURN_SCHEME) { returnAddress, _ ->
            // iOS also gives a reason when there is no address; closing the sheet is the only common one.
            sheet = null
            onClosed(returnAddress?.absoluteString)
        }
        newSheet.presentationContextProvider = place
        sheet = newSheet
        return newSheet.start()
    }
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
