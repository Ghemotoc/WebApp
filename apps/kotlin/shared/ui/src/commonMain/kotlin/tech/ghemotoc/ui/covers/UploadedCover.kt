/*
 * A cover the writer uploaded (APPS-PIC-1; the website's
 * src/features/pictures/components/StoryCoverArt.tsx).
 * Who calls it: StoryCover, for a story whose cover is an upload.
 * What it calls next: CoverRepository for the file's address and LoadedPicture for the file.
 *
 * A picture shows only when the database hands out its file (CLAUDE.md rule 19). One that is
 * still in its check shows a box saying so; one that was removed, or can't be loaded, leaves the
 * automatic cover, so a shelf never has a hole.
 */
package tech.ghemotoc.ui.covers

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.text.style.TextAlign
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.PictureView
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.pictures.LoadedPicture
import tech.ghemotoc.ui.pictures.PictureAnswer
import tech.ghemotoc.ui.pictures.rememberPictureAnswer
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.common__pictures__beingChecked
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * An uploaded cover.
 *
 * @property storySlug the story whose picture it is.
 * @property hasLabel true for the Picture look: the paper label with the title and the writer over
 *   the picture. False for the Custom look: the picture alone.
 * @property picked the picture the writer picked on this phone a moment ago, shown in place of the
 *   one in the account; null everywhere else.
 */
data class CoverUpload(val storySlug: String, val hasLabel: Boolean, val picked: ImageBitmap? = null)

/** What fills the cover's box. */
sealed interface UploadedCoverPart {
    /** On its way: a quiet box, so the automatic cover doesn't flash first. */
    data object Waiting : UploadedCoverPart

    /** The writer's picture. */
    data class Picture(val view: PictureView.Shown) : UploadedCoverPart

    /** Still in its check. */
    data object BeingChecked : UploadedCoverPart

    /** The automatic cover. */
    data object Automatic : UploadedCoverPart
}

/** Which part shows; [hasFailed] is true when the file itself could not be downloaded. */
fun uploadedCoverPart(answer: PictureAnswer, hasFailed: Boolean): UploadedCoverPart = when (answer) {
    PictureAnswer.Asking -> UploadedCoverPart.Waiting
    PictureAnswer.Failed -> UploadedCoverPart.Automatic
    is PictureAnswer.Known -> when (val view = answer.view) {
        is PictureView.Shown -> if (hasFailed) UploadedCoverPart.Automatic else UploadedCoverPart.Picture(view)
        PictureView.BeingChecked -> UploadedCoverPart.BeingChecked
        PictureView.Removed, null -> UploadedCoverPart.Automatic
    }
}

/**
 * Fills the cover's box with the uploaded picture.
 *
 * @param hasRoomForWords false on a small cover, where the words stand beside it.
 * @param label the paper label, drawn over the picture when the writer picked the Picture look.
 * @param automatic the automatic cover.
 */
@Composable
internal fun BoxScope.UploadedCover(
    upload: CoverUpload,
    hasRoomForWords: Boolean,
    label: @Composable () -> Unit,
    automatic: @Composable () -> Unit,
) {
    if (upload.picked != null) {
        Image(upload.picked, contentDescription = null, Modifier.fillMaxSize(), contentScale = ContentScale.Crop)
        if (upload.hasLabel && hasRoomForWords) label()
        return
    }
    val covers = LocalGhemotocBackend.current.covers
    val answer = rememberPictureAnswer(upload.storySlug) { covers.uploadedCover(upload.storySlug) }
    var isLoaded by remember(upload.storySlug) { mutableStateOf(false) }
    var hasFailed by remember(upload.storySlug) { mutableStateOf(false) }
    when (val part = uploadedCoverPart(answer, hasFailed)) {
        UploadedCoverPart.Automatic -> automatic()
        UploadedCoverPart.Waiting -> QuietBox()
        UploadedCoverPart.BeingChecked -> QuietBox(hasWords = hasRoomForWords)
        is UploadedCoverPart.Picture -> {
            if (!isLoaded) QuietBox()
            LoadedPicture(
                picture = part.view,
                // The title stands beside every cover, or is its spoken name.
                description = null,
                // Uploads are 5 by 8; the box is 2 by 3 and crops the rest, as on the website.
                contentScale = ContentScale.Crop,
                onLoaded = { isLoaded = true },
                // A repeat that fails keeps the picture that is already there.
                onFailed = { if (!isLoaded) hasFailed = true },
                modifier = Modifier.fillMaxSize(),
            )
            if (isLoaded && upload.hasLabel && hasRoomForWords) label()
        }
    }
}

/** A plain box over the automatic cover's colour, with a line when the picture is in its check. */
@Composable
private fun QuietBox(hasWords: Boolean = false) {
    val colors = GhemotocTokens.colors
    Box(Modifier.fillMaxSize().background(colors.panel).padding(GhemotocSpace.small), contentAlignment = Alignment.Center) {
        if (!hasWords) return@Box
        Text(
            stringResource(Res.string.common__pictures__beingChecked),
            style = GhemotocText.meta,
            color = colors.meta,
            textAlign = TextAlign.Center,
        )
    }
}
