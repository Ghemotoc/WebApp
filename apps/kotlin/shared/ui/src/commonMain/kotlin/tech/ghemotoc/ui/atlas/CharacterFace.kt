/*
 * A character's face: their picture once it may show, else their initials (S1-E16-41).
 * Who calls it: every list and page with a character, and the window that changes the picture.
 * What it calls next: PictureRepository for the address, Coil for the file.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.unit.Dp
import tech.ghemotoc.core.api.PictureStateAnswer
import tech.ghemotoc.data.AtlasCharacter
import tech.ghemotoc.data.PictureView
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.pictures.LoadedPicture
import tech.ghemotoc.ui.pictures.PictureAnswer
import tech.ghemotoc.ui.pictures.rememberPictureAnswer
import tech.ghemotoc.ui.profile.PersonCircle

/**
 * The circle.
 *
 * @param size its width.
 * @param description the writer's words about the picture, or null where the name beside it is enough.
 */
@Composable
internal fun CharacterFace(character: AtlasCharacter, size: Dp, description: String? = null) {
    Box {
        // The initials stay under the picture, so a slow or failed download leaves no hole.
        PersonCircle(character.name, character.id, storedColour = null, size)
        character.picture?.let { FacePicture(it, size, description) }
    }
}

@Composable
private fun FacePicture(picture: PictureStateAnswer, size: Dp, description: String?) {
    val pictures = LocalGhemotocBackend.current.pictures
    val answer = rememberPictureAnswer(picture) { pictures.view(picture) }
    val shown = (answer as? PictureAnswer.Known)?.view as? PictureView.Shown ?: return
    LoadedPicture(shown, description, ContentScale.Crop, onLoaded = {}, onFailed = {}, Modifier.size(size).clip(CircleShape))
}
