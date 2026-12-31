/*
 * The window with a character's picture: choose one, say what it shows, take it away
 * (S1-E16-41; the website's CharacterPicture.tsx).
 * Who calls it: CharacterPage, from the menu.
 * What it calls next: the phone's photo picker and CharacterDetailsRepository.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.layout.ContentScale
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AtlasCharacter
import tech.ghemotoc.data.CharacterDetailsRepository
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.then
import tech.ghemotoc.ui.components.CenteredHint
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.pictures.PickedPicture
import tech.ghemotoc.ui.pictures.rememberPicturePicker
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__picture__offline
import tech.ghemotoc.ui.resources.atlas__characters__picture__alt
import tech.ghemotoc.ui.resources.atlas__characters__picture__altHint
import tech.ghemotoc.ui.resources.atlas__characters__picture__checking
import tech.ghemotoc.ui.resources.atlas__characters__picture__heading
import tech.ghemotoc.ui.resources.atlas__characters__picture__hint
import tech.ghemotoc.ui.resources.atlas__characters__picture__remove
import tech.ghemotoc.ui.resources.atlas__characters__picture__removed
import tech.ghemotoc.ui.resources.atlas__characters__picture__upload
import tech.ghemotoc.ui.resources.atlas__characters__picture__waiting_for_person
import tech.ghemotoc.ui.resources.atlas__readers__item__saveFailed
import tech.ghemotoc.ui.resources.common__pictures__failed__not_allowed
import tech.ghemotoc.ui.resources.common__pictures__failed__unreachable
import tech.ghemotoc.ui.resources.manageChapters__save
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The longest description of a picture (the database's limit). */
private const val LONGEST_DESCRIPTION = 300

/** The window. A picked photo is only sent with Save, so closing the window changes nothing. */
@Composable
internal fun CharacterPictureWindow(character: AtlasCharacter, storyId: String, model: AtlasPageModel<CharacterContent>, onClose: () -> Unit) {
    val repository = LocalGhemotocBackend.current.characterDetails
    val saving by model.saving.collectAsStateWithLifecycle()
    var picked by remember { mutableStateOf<PickedPicture?>(null) }
    var isUnreadable by remember { mutableStateOf(false) }
    var words by rememberSaveable { mutableStateOf(character.pictureAlt) }
    val choose = rememberPicturePicker { photo ->
        isUnreadable = photo == null
        if (photo != null) picked = photo
    }
    val hasPicture = character.picture != null
    val save = { model.save({ repository.changePicture(storyId, character, picked, words.trim()) }) { onClose() } }
    WindowPage(
        stringResource(Res.string.atlas__characters__picture__heading),
        onClose,
        buttons = {
            // Without a picture there is nothing to save yet, so choosing one is the main thing.
            val pick = stringResource(Res.string.atlas__characters__picture__upload)
            if (hasPicture || picked != null) {
                MainButton(stringResource(Res.string.manageChapters__save), save, isResting = saving.isBusy)
                QuietButton(pick, choose, isResting = saving.isBusy)
            } else {
                MainButton(pick, choose)
            }
        },
        problem = if (isUnreadable) stringResource(Res.string.common__pictures__failed__not_allowed) else problemWords(saving.failure),
        closesOnTapOutside = false,
    ) {
        Preview(character, picked)
        if (hasPicture || picked != null) {
            TextField(
                stringResource(Res.string.atlas__characters__picture__alt),
                words,
                { words = it.replace('\n', ' ').take(LONGEST_DESCRIPTION) },
                hint = stringResource(Res.string.atlas__characters__picture__altHint),
                minLines = 2,
                isLocked = saving.isBusy,
            )
        }
        if (hasPicture && picked == null) {
            val remove = { model.save({ repository.removePicture(character.id) }) { onClose() } }
            LinkButton(stringResource(Res.string.atlas__characters__picture__remove), remove, isResting = saving.isBusy)
        }
    }
}

/** Sends the new photo, if there is one, then the words when they changed. */
private suspend fun CharacterDetailsRepository.changePicture(
    storyId: String,
    character: AtlasCharacter,
    picked: PickedPicture?,
    words: String,
): DataResult<Unit> {
    val sent = if (picked == null) DataResult.Success(Unit) else setPicture(storyId, character.id, picked.file)
    return sent.then { if (words == character.pictureAlt) DataResult.Success(Unit) else describePicture(character.id, words) }
}

/** The face as it will look, where the picture stands and what may be in it. */
@Composable
private fun Preview(character: AtlasCharacter, picked: PickedPicture?) {
    Column(Modifier.fillMaxWidth(), Arrangement.spacedBy(GhemotocSpace.small), Alignment.CenterHorizontally) {
        if (picked == null) {
            CharacterFace(character, GhemotocSize.portraitLarge)
        } else {
            Image(picked.image, contentDescription = null, Modifier.size(GhemotocSize.portraitLarge).clip(CircleShape), contentScale = ContentScale.Crop)
        }
        val note = character.picture?.let { stateNote(it.state) }.takeIf { picked == null }
        CenteredHint(stringResource(note ?: Res.string.atlas__characters__picture__hint))
    }
}

/** Why the picture on the sheet doesn't show, or null when it does. */
private fun stateNote(state: String): StringResource? = when (state) {
    "checking" -> Res.string.atlas__characters__picture__checking
    "waiting_for_person" -> Res.string.atlas__characters__picture__waiting_for_person
    "removed" -> Res.string.atlas__characters__picture__removed
    else -> null
}

/** Why it didn't save. */
@Composable
private fun problemWords(failure: DataResult.Failure?): String? = when (failure?.problem) {
    DataProblem.Offline -> stringResource(Res.string.appWrite__picture__offline)
    DataProblem.NotAllowed, DataProblem.Paused -> stringResource(Res.string.common__pictures__failed__not_allowed)
    DataProblem.TooMany -> stringResource(Res.string.common__pictures__failed__unreachable)
    else -> failureWords(failure, Res.string.atlas__readers__item__saveFailed)
}
