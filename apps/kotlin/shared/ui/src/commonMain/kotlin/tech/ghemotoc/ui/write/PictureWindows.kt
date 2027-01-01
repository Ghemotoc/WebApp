/*
 * The windows of a picture in a chapter: a new one with its alt text, and the alt text alone
 * (S1-E16-43; boards D25c, D25d and D25e of 28 Dec 2026).
 * Who calls it: EditorWindows.kt, and LayoutPhotoWindows.kt for a recipe or a how-to.
 * What it calls next: EditorTools, which knows whether the photo is on its way.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.KeyboardCapitalization
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.pictures.PickedPicture
import tech.ghemotoc.ui.pictures.widestFor
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStates__tryAgain
import tech.ghemotoc.ui.resources.appWrite__picture__offline
import tech.ghemotoc.ui.resources.appWrite__picture__people
import tech.ghemotoc.ui.resources.common__pictures__failed__not_allowed
import tech.ghemotoc.ui.resources.common__pictures__failed__too_many
import tech.ghemotoc.ui.resources.common__pictures__failed__unreachable
import tech.ghemotoc.ui.resources.editor__errors__altTooLong
import tech.ghemotoc.ui.resources.editor__pictureDialog__altHint
import tech.ghemotoc.ui.resources.editor__pictureDialog__altLabel
import tech.ghemotoc.ui.resources.editor__pictureDialog__checkNote
import tech.ghemotoc.ui.resources.editor__pictureDialog__heading
import tech.ghemotoc.ui.resources.editor__pictureDialog__missingAlt
import tech.ghemotoc.ui.resources.editor__pictureDialog__uploading
import tech.ghemotoc.ui.resources.editor__picture__label
import tech.ghemotoc.ui.resources.editor__picture__replace
import tech.ghemotoc.ui.resources.editor__play__cast__save
import tech.ghemotoc.ui.resources.editor__play__nameBar__add
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The lines the alt text's field is high before anything is typed. */
private const val ALT_LINES = 3

/** A photo that isn't in the chapter yet. @property alt the words it starts with. @property isReplacing it takes another one's place. */
class PhotoToSend(val picked: PickedPicture, val alt: String, val isReplacing: Boolean)

/**
 * The photo, its alt text and what may not be in a picture. When sending fails, both stay.
 *
 * @param onSend sends it with its alt text.
 */
@Composable
internal fun NewPictureWindow(sending: PhotoToSend, tools: EditorTools, onClose: () -> Unit, onSend: (String) -> Unit) {
    val alt = rememberAlt(sending.alt)
    val problem = tools.pictureProblem
    val send = { alt.ifWritten(onSend) }
    val word = when {
        tools.isBusy -> Res.string.editor__pictureDialog__uploading
        problem != null -> Res.string.appStates__tryAgain
        sending.isReplacing -> Res.string.editor__picture__replace
        else -> Res.string.editor__play__nameBar__add
    }
    WindowPage(
        stringResource(if (sending.isReplacing) Res.string.editor__picture__replace else Res.string.editor__pictureDialog__heading),
        onClose,
        closesOnTapOutside = false,
        problem = problem?.let { pictureProblemWords(it) },
        buttons = {
            // Read out when it says that the picture is on its way.
            MainButton(stringResource(word), send, Modifier.semantics { liveRegion = LiveRegionMode.Polite }, isResting = tools.isBusy)
        },
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.wide), horizontalAlignment = Alignment.CenterHorizontally) {
            val photo = sending.picked.image
            // A tall photo gets narrower, so that the field for its alt text shows without scrolling.
            val widest = widestFor(Size(photo.width.toFloat(), photo.height.toFloat()), GhemotocSize.tallestPreview)
            DrawnPicture(photo, alt = null, Modifier.widthIn(max = minOf(widest, GhemotocSize.picturePreview)))
            AltField(alt, isLocked = tools.isBusy)
            Column(Modifier.fillMaxWidth(), Arrangement.spacedBy(GhemotocSpace.tiny)) {
                HintLine(stringResource(Res.string.appWrite__picture__people))
                HintLine(stringResource(Res.string.editor__pictureDialog__checkNote))
            }
        }
    }
}

/** The alt text of a picture that is in the chapter. @param words as it is now. */
@Composable
internal fun AltTextWindow(words: String, onClose: () -> Unit, onSave: (String) -> Unit) {
    val alt = rememberAlt(words)
    WindowPage(
        stringResource(Res.string.editor__picture__label),
        onClose,
        closesOnTapOutside = false,
        buttons = {
            MainButton(stringResource(Res.string.editor__play__cast__save), { alt.ifWritten(onSave) })
        },
    ) { AltField(alt, isLocked = false, rememberFirstField()) }
}

/** The words being written about a picture. */
private class AltDraft(words: MutableState<String>, isMissing: MutableState<Boolean>) {
    var words by words
    var isMissing by isMissing

    /** Goes on with the words, or says that they are needed. */
    fun ifWritten(goOn: (String) -> Unit) {
        val written = words.trim()
        isMissing = written.isEmpty()
        if (!isMissing && written.length <= LONGEST_ALT) goOn(written)
    }
}

@Composable
private fun rememberAlt(first: String): AltDraft {
    val words = rememberSaveable { mutableStateOf(first) }
    val isMissing = rememberSaveable { mutableStateOf(false) }
    return remember(words, isMissing) { AltDraft(words, isMissing) }
}

@Composable
private fun AltField(alt: AltDraft, isLocked: Boolean, fieldModifier: Modifier = Modifier) = TextField(
    stringResource(Res.string.editor__pictureDialog__altLabel),
    alt.words,
    {
        alt.words = it.replace('\n', ' ')
        alt.isMissing = false
    },
    fieldModifier = fieldModifier,
    typing = FieldTyping(KeyboardOptions(capitalization = KeyboardCapitalization.Sentences)),
    hint = stringResource(Res.string.editor__pictureDialog__altHint),
    problem = when {
        alt.isMissing -> stringResource(Res.string.editor__pictureDialog__missingAlt)
        alt.words.trim().length > LONGEST_ALT -> stringResource(Res.string.editor__errors__altTooLong)
        else -> null
    },
    minLines = ALT_LINES,
    isLocked = isLocked,
)

@Composable
private fun pictureProblemWords(problem: PictureProblem): String = when {
    problem.problem == DataProblem.Offline -> stringResource(Res.string.appWrite__picture__offline)
    problem.problem == DataProblem.TooMany && problem.minutes != null ->
        stringResource(Res.string.common__pictures__failed__too_many, problem.minutes)
    problem.problem == DataProblem.NotAllowed || problem.problem == DataProblem.Paused ->
        stringResource(Res.string.common__pictures__failed__not_allowed)
    else -> stringResource(Res.string.common__pictures__failed__unreachable)
}
