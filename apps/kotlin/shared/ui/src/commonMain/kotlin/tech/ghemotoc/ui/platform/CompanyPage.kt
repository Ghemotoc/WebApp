/*
 * Opens Google's or Apple's sign-in page and brings the person back (APPS-SOCIAL-1).
 * Who calls it: SignInScreen, for CompanySignInFlow.
 * What it calls next: androidMain (a browser tab inside the app) and iosMain (Apple's own sign-in
 * sheet). Both are the phone's real browser, so the app never sees what is typed there, and
 * somebody already logged in to Google doesn't type a password again.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable

/** What happens to the page. */
interface CompanyPageEvents {
    /** The page is on screen. */
    fun pageOpened()

    /**
     * The person is back.
     * @param returnAddress what the page came back with, or null when it was only closed.
     */
    fun pageClosed(returnAddress: String?)

    /** The phone couldn't open it, for example because it has no browser. */
    fun pageFailed()
}

/**
 * Opens [address] once each time it changes, and tells [events] what happens next. Draws nothing.
 *
 * @param address the page, or null while there is none to open.
 */
@Composable
expect fun CompanyPage(address: String?, events: CompanyPageEvents)
