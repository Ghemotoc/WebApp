/*
 * A photo of a recipe or a how-to: the one at the top and the one of a step (S1-E16-44; boards D26,
 * D26c and D27, and D25c to D25e for its windows).
 * Who calls it: RecipeForm and HowToForm for the top, RowFields for a step, LayoutChapterPage for
 * the windows.
 * What it calls next: LayoutPhotos, and the picture parts of the chapter editor.
 */
package tech.ghemotoc.ui.recipes

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.unit.Dp
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ChapterPlace
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.pictures.rememberPicturePicker
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.common__pictures__failed__wrong_type
import tech.ghemotoc.ui.resources.editor__errors__tooManyPictures
import tech.ghemotoc.ui.resources.editor__layoutPicture__add
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.write.AltTextWindow
import tech.ghemotoc.ui.write.EditorTools
import tech.ghemotoc.ui.write.NewPictureWindow
import tech.ghemotoc.ui.write.PictureActions
import tech.ghemotoc.ui.write.PictureWithMenu

/**
 * What the photos of the page need.
 *
 * @property onPick opens the phone's photos for a spot.
 */
internal class PhotoTools(val photos: LayoutPhotos, val editor: EditorTools, val onPick: (PhotoSpot) -> Unit)

/** The tools; the page itself keeps the way to the phone's photos, so it outlives the windows. */
@Composable
internal fun rememberPhotoTools(page: LayoutPage, editor: EditorTools): PhotoTools {
    val openPhotos = rememberPicturePicker(page.photos::picked)
    return PhotoTools(page.photos, editor) { spot -> if (page.photos.ask(spot)) openPhotos() }
}

/** The photo at the top with its name, or the button that adds one. */
@Composable
internal fun TopPhoto(tools: PhotoTools, label: String, hint: String) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        Text(label, style = GhemotocText.label, color = GhemotocTokens.colors.heading)
        PhotoOrButton(tools, PhotoSpot.Top, GhemotocSize.tallestStepPhoto)
        if (tools.photos.at(PhotoSpot.Top) == null) HintLine(hint)
    }
}

/** The photo of the open step, or the button that adds one. */
@Composable
internal fun StepPhoto(tools: PhotoTools) = Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
    PhotoOrButton(tools, PhotoSpot.Step, GhemotocSize.tallestPreview)
}

@Composable
private fun PhotoOrButton(tools: PhotoTools, spot: PhotoSpot, tallest: Dp) {
    val photo = tools.photos.at(spot)
    if (photo == null) {
        QuietButton(stringResource(Res.string.editor__layoutPicture__add), { tools.onPick(spot) }, icon = GhemotocIcons.Picture)
    } else {
        val actions = PictureActions(
            onWords = { tools.photos.editWords(spot) },
            onReplace = { tools.onPick(spot) },
            onRemove = { tools.photos.remove(spot) },
        )
        PictureWithMenu(photo.id, photo.alt, tools.editor, actions, tallest)
    }
    val refusal = tools.photos.refusalAt(spot) ?: return
    val words = if (refusal.isTooMany) Res.string.editor__errors__tooManyPictures else Res.string.common__pictures__failed__wrong_type
    ProblemLine(stringResource(words))
}

/** The window of a photo, while one is open: a new photo with its alt text, or the alt text alone. */
@Composable
internal fun PhotoWindows(place: ChapterPlace, tools: PhotoTools) {
    val photos = tools.photos
    val close = {
        photos.close()
        tools.editor.forgetPictureProblem()
    }
    when (val open = photos.window) {
        is PhotoWindow.New -> NewPictureWindow(open.sending, tools.editor, close) { alt ->
            tools.editor.sendPhoto(place, open.sending.picked) { id -> photos.arrived(open, id, alt) }
        }
        is PhotoWindow.Words -> AltTextWindow(open.alt, close) { alt -> photos.describe(open.spot, alt) }
        null -> Unit
    }
}
