/*
 * Downloads and draws one picture from a signed address (APPS-PIC-1).
 * Who calls it: UploadedCover and ChapterPicture.
 * What it calls next: Coil, the image library both phones share, over the same Ktor network code
 * as the database (gradle/libs.versions.toml).
 */
package tech.ghemotoc.ui.pictures

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.layout.ContentScale
import coil3.compose.AsyncImage
import coil3.compose.LocalPlatformContext
import coil3.request.ImageRequest
import kotlinx.coroutines.delay
import tech.ghemotoc.data.ASK_PICTURES_AGAIN
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.PictureView

/** Where a picture is on its way to the screen. */
sealed interface PictureAnswer {
    /** The database hasn't answered yet. */
    data object Asking : PictureAnswer

    /** What to draw; null when there is no picture this reader may see. */
    data class Known(val view: PictureView?) : PictureAnswer

    /** It could not be asked. */
    data object Failed : PictureAnswer
}

/**
 * Asks for a picture and asks again while it stays on screen, so its address never runs out.
 *
 * @param key which picture; another key starts over.
 * @param ask the repository's question.
 */
@Composable
internal fun rememberPictureAnswer(key: Any, ask: suspend () -> DataResult<PictureView?>): PictureAnswer {
    var answer by remember(key) { mutableStateOf<PictureAnswer>(PictureAnswer.Asking) }
    LaunchedEffect(key) {
        while (true) {
            answer = answerAfter(answer, ask())
            delay(ASK_PICTURES_AGAIN)
        }
    }
    return answer
}

/** The next answer: a failed repeat keeps the picture that is already on screen. */
fun answerAfter(current: PictureAnswer, result: DataResult<PictureView?>): PictureAnswer = when (result) {
    is DataResult.Success -> PictureAnswer.Known(result.value)
    is DataResult.Failure -> if (current is PictureAnswer.Known) current else PictureAnswer.Failed
}

/**
 * The picture.
 *
 * @param picture its address and its lasting key. The key names the file in the phone's memory and
 *   storage, so a new address never downloads the same file again.
 * @param description the writer's alt text, or null when the words beside it say it.
 * @param onLoaded the picture arrived, with its own size in pixels.
 * @param onFailed it could not be downloaded.
 */
@Composable
internal fun LoadedPicture(
    picture: PictureView.Shown,
    description: String?,
    contentScale: ContentScale,
    onLoaded: (Size) -> Unit,
    onFailed: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val context = LocalPlatformContext.current
    val request = remember(picture, context) {
        ImageRequest.Builder(context)
            .data(picture.address)
            .memoryCacheKey(picture.fileKey)
            .diskCacheKey(picture.fileKey)
            // Under a new address the copy in memory shows at once, with no flash.
            .placeholderMemoryCacheKey(picture.fileKey)
            .build()
    }
    AsyncImage(
        model = request,
        contentDescription = description,
        modifier = modifier,
        contentScale = contentScale,
        onSuccess = { onLoaded(it.painter.intrinsicSize) },
        onError = { onFailed() },
    )
}
