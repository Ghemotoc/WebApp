/*
 * Didit's page on an iPhone or iPad, in Safari inside the app (S1-E16-21).
 * Who calls it: AgeCheckScreen, through the expect function in commonMain; the iPhone
 * bridge calls returnedFromAddress() when iOS opens the app with one of its own addresses.
 * What it calls next: SFSafariViewController, which has Safari's camera and shows the site's name.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.uikit.LocalUIViewController
import kotlinx.coroutines.channels.BufferOverflow
import kotlinx.coroutines.flow.MutableSharedFlow
import platform.Foundation.NSURL
import platform.SafariServices.SFSafariViewController
import platform.SafariServices.SFSafariViewControllerDelegateProtocol
import platform.UIKit.UIViewController
import platform.darwin.NSObject
import tech.ghemotoc.data.COMPANY_RETURN_SCHEME

/** One signal each time the website sends the member back to the app. */
private val returns = MutableSharedFlow<Unit>(extraBufferCapacity = 1, onBufferOverflow = BufferOverflow.DROP_OLDEST)

/**
 * iOS opened the app with [address]. Only the one from the age check means anything, and it means
 * only "the member is back"; whatever else it says is ignored.
 */
internal fun returnedFromAddress(address: String) {
    val place = address.substringBefore('?').substringBefore('#').trimEnd('/')
    if (place == "$COMPANY_RETURN_SCHEME://$AGE_CHECK_RETURN_HOST") returns.tryEmit(Unit)
}

/** Holds the open page: Safari keeps no hold on whoever listens to it. */
private class SafariHolder(private val screen: UIViewController, private val onClosed: () -> Unit) {
    private var page: SFSafariViewController? = null

    private val listener = object : NSObject(), SFSafariViewControllerDelegateProtocol {
        /** Done, at the top of the page. */
        override fun safariViewControllerDidFinish(controller: SFSafariViewController) {
            page = null
            onClosed()
        }
    }

    /** Shows [address]. */
    fun open(address: NSURL) {
        val newPage = SFSafariViewController(uRL = address)
        newPage.delegate = listener
        page = newPage
        screen.presentViewController(newPage, animated = true, completion = null)
    }

    /** The website sent the member back: the page goes, and the app asks. */
    fun close() {
        page?.dismissViewControllerAnimated(true, completion = null)
        page = null
        onClosed()
    }
}

/** Safari, inside the app. */
@Composable
actual fun AgeCheckPage(address: String?, events: AgeCheckPageEvents) {
    val screen = LocalUIViewController.current
    val latest by rememberUpdatedState(events)
    val holder = remember(screen) { SafariHolder(screen) { latest.onClosed() } }
    LaunchedEffect(holder) { returns.collect { holder.close() } }
    LaunchedEffect(address) {
        if (address == null) return@LaunchedEffect
        val page = NSURL.URLWithString(address)
        if (page == null) {
            latest.onFailed()
        } else {
            holder.open(page)
            latest.onOpened()
        }
    }
}
