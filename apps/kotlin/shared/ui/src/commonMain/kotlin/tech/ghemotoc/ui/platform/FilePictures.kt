/*
 * Makes a picture of the writer's ready to stand in a Word file or a PDF (S1-E16-41; the website's
 * src/features/data-export/lib/pictureForWord.ts).
 * Who calls it: OwnPictures.kt.
 * What it calls next: androidMain and iosMain, one answer per platform.
 *
 * The account holds JPEG, PNG and WebP; Word doesn't know WebP, so every picture becomes a JPEG.
 */
package tech.ghemotoc.ui.platform

import tech.ghemotoc.ui.bookfile.BookPicture

/**
 * The picture as a JPEG on white, at most [longestSide] pixels.
 *
 * @param isSquare cuts the middle out, for a character's small picture.
 * @return null when the phone can't read [bytes] as a picture.
 */
internal expect fun pictureForFile(bytes: ByteArray, longestSide: Int, isSquare: Boolean = false): BookPicture?

/** The size that keeps a shape with its longest side at most [longestSide]; it never grows. */
internal fun sizeWithin(longestSide: Int, width: Int, height: Int): Pair<Int, Int> {
    val scale = minOf(1.0, longestSide.toDouble() / maxOf(width, height))
    return maxOf(1, (width * scale).toInt()) to maxOf(1, (height * scale).toInt())
}

/** The JPEG quality for a file that is read and printed. */
internal const val FILE_PICTURE_QUALITY = 85
