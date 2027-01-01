/*
 * One photo the writer picked, ready to send and ready to draw (S1-E16-35, S1-E16-43).
 * Who calls it: the cover of a story, and a picture in a chapter.
 * What it calls next: the phone's photo picker.
 */
package tech.ghemotoc.ui.pictures

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.graphics.ImageBitmap
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.jetbrains.compose.resources.decodeToImageBitmap
import tech.ghemotoc.data.ReadyPicture
import tech.ghemotoc.ui.platform.PickedPhoto
import tech.ghemotoc.ui.platform.rememberPhotoPicker

/** The photo picked a moment ago. @property file what is sent. @property image the same, to draw. */
class PickedPicture(val file: ReadyPicture, val image: ImageBitmap)

/** Opens the photos. @param onPicked gets null for a file the phone can't read. */
@Composable
internal fun rememberPicturePicker(onPicked: (PickedPicture?) -> Unit): () -> Unit {
    val scope = rememberCoroutineScope()
    val tell by rememberUpdatedState(onPicked)
    return rememberPhotoPicker { photo ->
        scope.launch {
            val picked = when (photo) {
                PickedPhoto.NotReadable -> null
                is PickedPhoto.Ready -> drawable(photo.picture)
            }
            tell(picked)
        }
    }
}

/** The photo with its drawing, or null when the file is damaged. */
private suspend fun drawable(picture: ReadyPicture): PickedPicture? = withContext(Dispatchers.Default) {
    runCatching { PickedPicture(picture, picture.jpeg.decodeToImageBitmap()) }.getOrNull()
}
