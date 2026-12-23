/*
 * The phone's own print window, which also saves a PDF (S1-E16-25).
 * Who calls it: CertificateScreen.
 * What it calls next: androidMain and iosMain, one answer per platform.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable

/**
 * Opens the print window.
 *
 * @return a function that takes the page, as a whole HTML document, and the name of the print job,
 *   which becomes the PDF's file name.
 */
@Composable
expect fun rememberPrintPage(): (html: String, name: String) -> Unit
