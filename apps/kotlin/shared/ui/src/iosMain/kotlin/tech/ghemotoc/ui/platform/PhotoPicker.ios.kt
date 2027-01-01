/*
 * Apple's photo picker, and its picture maker (S1-E16-35).
 * Who calls it: the cover screens, through commonMain.
 * What it calls next: PHPickerViewController, which runs outside the app and needs no permission;
 * UIImage draws the photo again, which turns it the right way up and leaves the camera's notes out.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.uikit.LocalUIViewController
import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.cinterop.addressOf
import kotlinx.cinterop.useContents
import kotlinx.cinterop.usePinned
import platform.CoreGraphics.CGRectMake
import platform.CoreGraphics.CGSizeMake
import platform.Foundation.NSData
import platform.PhotosUI.PHPickerConfiguration
import platform.PhotosUI.PHPickerFilter
import platform.PhotosUI.PHPickerResult
import platform.PhotosUI.PHPickerViewController
import platform.PhotosUI.PHPickerViewControllerDelegateProtocol
import platform.UIKit.UIGraphicsImageRenderer
import platform.UIKit.UIGraphicsImageRendererFormat
import platform.UIKit.UIImage
import platform.UIKit.UIImageJPEGRepresentation
import platform.UIKit.UIViewController
import platform.darwin.NSObject
import platform.darwin.dispatch_async
import platform.darwin.dispatch_get_main_queue
import platform.posix.memcpy
import tech.ghemotoc.data.ReadyPicture

/** The type every picture on an iPhone belongs to. */
private const val ANY_PICTURE = "public.image"

/** Hears what the writer picked. The window holds it weakly, so the screen has to keep it. */
private class PhotoAnswer(private val onPicked: (PickedPhoto) -> Unit) : NSObject(), PHPickerViewControllerDelegateProtocol {
    override fun picker(picker: PHPickerViewController, didFinishPicking: List<*>) {
        picker.dismissViewControllerAnimated(true, completion = null)
        val photo = (didFinishPicking.firstOrNull() as? PHPickerResult)?.itemProvider ?: return
        photo.loadDataRepresentationForTypeIdentifier(ANY_PICTURE) { data, _ ->
            // Apple answers beside the main thread, which is also the right place to shrink a picture.
            val answer = data?.let { UIImage.imageWithData(it) }?.let { ready(it) } ?: PickedPhoto.NotReadable
            dispatch_async(dispatch_get_main_queue()) { onPicked(answer) }
        }
    }
}

/** Apple's window. */
@Composable
actual fun rememberPhotoPicker(onPicked: (PickedPhoto) -> Unit): () -> Unit {
    val screen = LocalUIViewController.current
    val tellPicked by rememberUpdatedState(onPicked)
    val answer = remember { PhotoAnswer { tellPicked(it) } }
    return { openPicker(screen, answer) }
}

private fun openPicker(screen: UIViewController, answer: PhotoAnswer) {
    val wanted = PHPickerConfiguration().apply {
        selectionLimit = 1
        filter = PHPickerFilter.imagesFilter
    }
    val window = PHPickerViewController(configuration = wanted)
    window.delegate = answer
    // A sheet that is already open has to open the next one.
    var front = screen
    while (true) front = front.presentedViewController ?: break
    front.presentViewController(window, animated = true, completion = null)
}

/** Draws the photo again on white, at the size that is sent, and writes the best JPEG that is small enough. */
@OptIn(ExperimentalForeignApi::class)
private fun ready(photo: UIImage): PickedPhoto {
    val (width, height) = photo.size.useContents { sentSize((width * photo.scale).toInt(), (height * photo.scale).toInt()) }
    if (width <= 0 || height <= 0) return PickedPhoto.NotReadable
    val look = UIGraphicsImageRendererFormat().apply {
        scale = 1.0
        opaque = true
    }
    val drawn = UIGraphicsImageRenderer(size = CGSizeMake(width.toDouble(), height.toDouble()), format = look).imageWithActions {
        photo.drawInRect(CGRectMake(0.0, 0.0, width.toDouble(), height.toDouble()))
    }
    val jpeg = jpegQualities.firstNotNullOfOrNull { quality ->
        UIImageJPEGRepresentation(drawn, quality / 100.0)?.takeIf { it.length <= HEAVIEST_PICTURE.toULong() }
    }
    return if (jpeg == null) PickedPhoto.NotReadable else PickedPhoto.Ready(ReadyPicture(jpeg.toBytes(), "photo"))
}

/** Apple's bytes as Kotlin's. */
@OptIn(ExperimentalForeignApi::class)
internal fun NSData.toBytes(): ByteArray {
    val bytes = ByteArray(length.toInt())
    if (bytes.isNotEmpty()) bytes.usePinned { memcpy(it.addressOf(0), this.bytes, length) }
    return bytes
}
