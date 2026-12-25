/*
 * Apple's print window (S1-E16-25).
 * Who calls it: CertificateScreen, through the expect function in commonMain.
 * What it calls next: UIKit's UIPrintInteractionController, which also saves a PDF.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.uikit.LocalUIViewController
import kotlinx.cinterop.ExperimentalForeignApi
import platform.UIKit.UIDevice
import platform.UIKit.UIMarkupTextPrintFormatter
import platform.UIKit.UIPrintInfo
import platform.UIKit.UIPrintInfoOrientation
import platform.UIKit.UIPrintInteractionController
import platform.UIKit.UIUserInterfaceIdiomPad

/** Apple's print window. */
@OptIn(ExperimentalForeignApi::class)
@Composable
actual fun rememberPrintPage(): (html: String, name: String) -> Unit {
    val screen = LocalUIViewController.current
    return remember(screen) {
        { html, name ->
            val window = UIPrintInteractionController.sharedPrintController
            val job = UIPrintInfo.printInfo()
            job.jobName = name
            job.orientation = UIPrintInfoOrientation.UIPrintInfoOrientationLandscape
            window.printInfo = job
            window.printFormatter = UIMarkupTextPrintFormatter(markupText = html)
            // On an iPad the window is a pop-over and needs a place to hang from.
            if (UIDevice.currentDevice.userInterfaceIdiom == UIUserInterfaceIdiomPad) {
                window.presentFromRect(screen.view.bounds, inView = screen.view, animated = true, completionHandler = null)
            } else {
                window.presentAnimated(true, completionHandler = null)
            }
        }
    }
}
