/*
 * Apple's side of FilePictures.kt (S1-E16-41): UIKit reads the picture and draws it again.
 * Who calls it: OwnPictures.kt, through pictureForFile(); the PDF's paper for toAppleData().
 * What it calls next: UIKit, which draws pictures away from the screen's own thread.
 */
package tech.ghemotoc.ui.platform

import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.cinterop.addressOf
import kotlinx.cinterop.convert
import kotlinx.cinterop.useContents
import kotlinx.cinterop.usePinned
import okio.ByteString.Companion.toByteString
import platform.CoreGraphics.CGRectMake
import platform.CoreGraphics.CGSizeMake
import platform.Foundation.NSData
import platform.Foundation.dataWithBytes
import platform.UIKit.UIColor
import platform.UIKit.UIGraphicsImageRenderer
import platform.UIKit.UIGraphicsImageRendererFormat
import platform.UIKit.UIImage
import platform.UIKit.UIImageJPEGRepresentation
import tech.ghemotoc.ui.bookfile.BookPicture

@OptIn(ExperimentalForeignApi::class)
internal actual fun pictureForFile(bytes: ByteArray, longestSide: Int, isSquare: Boolean): BookPicture? {
    // Step 1: read it.
    val picture = UIImage.imageWithData(bytes.toAppleData()) ?: return null
    val (fullWidth, fullHeight) = picture.size.useContents { (width * picture.scale).toInt() to (height * picture.scale).toInt() }
    if (fullWidth <= 0 || fullHeight <= 0) return null
    // Step 2: the page it is drawn on, and how large the whole picture is there: a square cuts its sides off.
    val side = minOf(fullWidth, fullHeight)
    val (pageWidth, pageHeight) =
        if (isSquare) sizeWithin(longestSide, side, side) else sizeWithin(longestSide, fullWidth, fullHeight)
    val scale = maxOf(pageWidth.toDouble() / fullWidth, pageHeight.toDouble() / fullHeight)
    val width = fullWidth * scale
    val height = fullHeight * scale
    val look = UIGraphicsImageRendererFormat().apply {
        this.scale = 1.0
        opaque = true
    }
    // Step 3: draw it and write the JPEG.
    val drawn = UIGraphicsImageRenderer(size = CGSizeMake(pageWidth.toDouble(), pageHeight.toDouble()), format = look)
        .imageWithActions { page ->
            UIColor.whiteColor.setFill()
            page?.fillRect(CGRectMake(0.0, 0.0, pageWidth.toDouble(), pageHeight.toDouble()))
            picture.drawInRect(CGRectMake((pageWidth - width) / 2, (pageHeight - height) / 2, width, height))
        }
    val jpeg = UIImageJPEGRepresentation(drawn, FILE_PICTURE_QUALITY / 100.0) ?: return null
    return BookPicture(jpeg.toBytes().toByteString(), pageWidth, pageHeight)
}

/** Kotlin's bytes as Apple's. */
@OptIn(ExperimentalForeignApi::class)
internal fun ByteArray.toAppleData(): NSData =
    if (isEmpty()) NSData() else usePinned { NSData.dataWithBytes(it.addressOf(0), size.convert()) }
