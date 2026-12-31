/*
 * Android's side of FilePictures.kt (S1-E16-41): BitmapFactory reads the picture and writes it again.
 * Who calls it: OwnPictures.kt, through pictureForFile().
 * What it calls next: Android's own pictures.
 */
package tech.ghemotoc.ui.platform

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import java.io.ByteArrayOutputStream
import okio.ByteString.Companion.toByteString
import tech.ghemotoc.ui.bookfile.BookPicture

internal actual fun pictureForFile(bytes: ByteArray, longestSide: Int, isSquare: Boolean): BookPicture? {
    // Step 1: read it, at half the size or less while it stays large enough: that saves memory.
    val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
    BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
    if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null
    val smaller = BitmapFactory.Options()
    val needed = if (isSquare) minOf(bounds.outWidth, bounds.outHeight) else maxOf(bounds.outWidth, bounds.outHeight)
    smaller.inSampleSize = Integer.highestOneBit(maxOf(1, needed / longestSide))
    val read = BitmapFactory.decodeByteArray(bytes, 0, bytes.size, smaller) ?: return null
    // Step 2: its middle, its size and a white page under it.
    val shape = if (isSquare) middleOf(read) else read
    val (width, height) = sizeWithin(longestSide, shape.width, shape.height)
    val drawn = onWhite(Bitmap.createScaledBitmap(shape, width, height, true))
    // Step 3: the JPEG.
    val jpeg = ByteArrayOutputStream()
    if (!drawn.compress(Bitmap.CompressFormat.JPEG, FILE_PICTURE_QUALITY, jpeg)) return null
    return BookPicture(jpeg.toByteArray().toByteString(), width, height)
}

/** The largest square in the middle. */
private fun middleOf(picture: Bitmap): Bitmap {
    val side = minOf(picture.width, picture.height)
    return Bitmap.createBitmap(picture, (picture.width - side) / 2, (picture.height - side) / 2, side, side)
}
