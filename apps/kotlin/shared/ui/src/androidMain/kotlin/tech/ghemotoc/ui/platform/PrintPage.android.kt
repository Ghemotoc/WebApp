/*
 * Android's print window (S1-E16-25).
 * Who calls it: CertificateScreen, through the expect function in commonMain.
 * What it calls next: a WebView that is never shown, which turns the page into sheets of paper, and
 * Android's PrintManager.
 */
package tech.ghemotoc.ui.platform

import android.content.Context
import android.print.PrintAttributes
import android.print.PrintManager
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.platform.LocalContext

/** Holds the page while it loads: Android drops a WebView nobody holds on to, and nothing prints. */
private class PagePrinter(private val context: Context) {
    private var page: WebView? = null

    /** Loads [html], then hands it to the print window. */
    fun print(html: String, name: String) {
        // Scripts stay off, as in every new WebView: the page is only words and their look.
        val view = WebView(context)
        view.webViewClient = object : WebViewClient() {
            override fun onPageFinished(finished: WebView, address: String?) = openPrintWindow(finished, name)
        }
        page = view
        view.loadDataWithBaseURL(null, html, "text/html", "utf-8", null)
    }

    private fun openPrintWindow(view: WebView, name: String) {
        val printer = context.getSystemService(Context.PRINT_SERVICE) as? PrintManager ?: return
        val paper = PrintAttributes.Builder().setMediaSize(PrintAttributes.MediaSize.ISO_A4.asLandscape()).build()
        printer.print(name, view.createPrintDocumentAdapter(name), paper)
        // The print window keeps what it needs from here on.
        page = null
    }
}

/** Android's print window. */
@Composable
actual fun rememberPrintPage(): (html: String, name: String) -> Unit {
    val context = LocalContext.current
    val printer = remember(context) { PagePrinter(context) }
    return printer::print
}
