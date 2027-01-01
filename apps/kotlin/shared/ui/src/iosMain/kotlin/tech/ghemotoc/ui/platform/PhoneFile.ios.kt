/*
 * The iPhone's share window for a file the app made (S1-E16-39).
 * Who calls it: shared screens, through commonMain, and BookWindows.ios.kt.
 * What it calls next: UIKit's UIActivityViewController. For a picture it also offers Save Image,
 * which needs NSPhotoLibraryAddUsageDescription in the app's Info.plist: without it iOS stops the app.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.uikit.LocalUIViewController
import platform.Foundation.NSURL
import platform.UIKit.UIActivityViewController
import platform.UIKit.UIViewController
import platform.UIKit.popoverPresentationController

/** Opens Apple's share window for [file] over this screen. */
internal fun UIViewController.share(file: PhoneFile) {
    val address = NSURL.fileURLWithPath(file.path.toString())
    val sheet = UIActivityViewController(activityItems = listOf(address), applicationActivities = null)
    // An iPad shows the sheet as a pop-over and stops the app when it has nothing to hang from.
    sheet.popoverPresentationController?.sourceView = view
    presentViewController(sheet, animated = true, completion = null)
}

/** Apple's share window. */
@Composable
actual fun rememberShareFile(): (PhoneFile) -> Unit {
    val screen = LocalUIViewController.current
    return remember(screen) { { file -> screen.share(file) } }
}
