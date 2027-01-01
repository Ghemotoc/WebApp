/*
 * The phone's own window for picking one photo (S1-E16-35; board X22), and making the photo ready to
 * send.
 * Who calls it: the cover of a new story and of Story settings.
 * What it calls next: androidMain and iosMain, one answer per platform. Neither asks for access to
 * the photos: the app only ever gets the one picture the writer picks.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import tech.ghemotoc.data.ReadyPicture

/** The longest side of a picture that is sent, in pixels; the website shrinks to the same. */
internal const val LONGEST_SIDE = 2560

/** The JPEG qualities to try, best first, until the file is small enough. */
internal val jpegQualities = listOf(85, 70, 55)

/** The heaviest file any picture place takes. */
internal const val HEAVIEST_PICTURE = 5 * 1024 * 1024

/** What came of picking. A writer who closes the window without a photo gives no answer. */
sealed interface PickedPhoto {
    /** Ready to send: a JPEG the right way up, without the place and time the camera wrote in it. */
    data class Ready(val picture: ReadyPicture) : PickedPhoto

    /** The phone can't read the file as a picture, or can't make it small enough. */
    data object NotReadable : PickedPhoto
}

/**
 * The window. Call it inside the window that has the button, so it opens above it.
 *
 * @param onPicked gets the photo.
 * @return opens the window.
 */
@Composable
expect fun rememberPhotoPicker(onPicked: (PickedPhoto) -> Unit): () -> Unit

/** The size that keeps the picture's shape with its longest side at most [LONGEST_SIDE]. */
internal fun sentSize(width: Int, height: Int): Pair<Int, Int> {
    val longest = maxOf(width, height)
    if (longest <= LONGEST_SIDE) return width to height
    val scale = LONGEST_SIDE.toDouble() / longest
    return maxOf(1, (width * scale).toInt()) to maxOf(1, (height * scale).toInt())
}
