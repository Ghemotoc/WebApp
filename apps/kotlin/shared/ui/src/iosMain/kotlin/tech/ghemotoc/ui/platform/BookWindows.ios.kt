/*
 * The iPhone's share window for a downloaded classic, its temporary folder and its JPEG maker
 * (S1-E16-32).
 * Who calls it: ClassicBookMaker, BookCover and the Download dialog, through commonMain.
 * What it calls next: UIKit's UIActivityViewController, which also offers Books and Save to Files.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asSkiaBitmap
import androidx.compose.ui.uikit.LocalUIViewController
import okio.Path
import okio.Path.Companion.toPath
import org.jetbrains.skia.EncodedImageFormat
import org.jetbrains.skia.Image
import platform.Foundation.NSTemporaryDirectory
import platform.Foundation.NSURL
import platform.UIKit.UIActivityViewController
import platform.UIKit.UIViewController
import platform.UIKit.popoverPresentationController
import tech.ghemotoc.ui.bookfile.BookFile

/** The folder's name inside the app's temporary folder. */
private const val FOLDER = "books"

/** The quality of the cover's JPEG, out of 100. */
private const val JPEG_QUALITY = 90

/** Apple's one window opens, saves and shares. */
private class AppleBookWindows(private val screen: UIViewController) : BookWindows {
    override val hasSaveWindow = false

    override fun open(file: BookFile): Boolean {
        val address = NSURL.fileURLWithPath(file.path.toString())
        val sheet = UIActivityViewController(activityItems = listOf(address), applicationActivities = null)
        // An iPad shows the sheet as a pop-over and stops the app when it has nothing to hang from.
        sheet.popoverPresentationController?.sourceView = screen.view
        screen.presentViewController(sheet, animated = true, completion = null)
        return true
    }

    override fun save(file: BookFile) {
        open(file)
    }
}

/** Apple's share window. It never says how a save ended, so [onSaved] gets no answer here. */
@Composable
actual fun rememberBookWindows(onSaved: (BookSaveOutcome) -> Unit): BookWindows {
    val screen = LocalUIViewController.current
    return remember(screen) { AppleBookWindows(screen) }
}

/** A folder in the app's temporary folder, which no other app can read. */
@Composable
internal actual fun bookFolder(): Path = NSTemporaryDirectory().toPath() / FOLDER

/** The JPEG maker of the library that draws the app. */
internal actual fun ImageBitmap.toJpeg(): ByteArray? =
    Image.makeFromBitmap(asSkiaBitmap()).encodeToData(EncodedImageFormat.JPEG, JPEG_QUALITY)?.bytes
