/*
 * A picture on the editor's page (S1-E16-43; board D25e of 28 Dec 2026).
 * Who calls it: EditorPaper.
 * What it calls next: ChapterPicture, which asks for the file; EditorTools for its words and for
 * another photo in its place.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.Image
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.DropdownMenu
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.role
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.MenuLine
import tech.ghemotoc.ui.ownstory.part
import tech.ghemotoc.ui.pictures.ChapterPicture
import tech.ghemotoc.ui.pictures.rememberPicturePicker
import tech.ghemotoc.ui.pictures.widestFor
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStory__moreOptions
import tech.ghemotoc.ui.resources.editor__pictureDialog__altLabel
import tech.ghemotoc.ui.resources.editor__picture__remove
import tech.ghemotoc.ui.resources.editor__picture__replace
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The picture; a tap marks it and opens its menu. */
@Composable
internal fun EditorPicture(part: EditorPart.Picture, page: ChapterEditorState, tools: EditorTools) {
    var isOpen by remember { mutableStateOf(false) }
    val replace = rememberPicturePicker { photo -> tools.picked(photo, part, page) }
    val mark = if (isOpen) Modifier.pictureMark(GhemotocTokens.colors.heading) else Modifier
    val hint = stringResource(Res.string.appStory__moreOptions)
    LaunchedEffect(part.id) { tools.readPictures(listOf(part.id)) }
    Box(mark.fillMaxWidth()) {
        Box(
            Modifier.clip(RoundedCornerShape(GhemotocRadii.card))
                .clickable(role = Role.Button, onClickLabel = hint) { isOpen = true },
        ) {
            PictureItself(part, tools)
        }
        // The menu opens at the picture's end, under it.
        Box(Modifier.align(Alignment.BottomEnd)) {
            PictureMenu(isOpen, onClose = { isOpen = false }, PictureActions(
                onWords = { tools.open(EditorWindow.AltText(part), page) },
                onReplace = {
                    page.holdPlace(tools.isWriting)
                    replace()
                },
                onRemove = { page.removePicture(part) },
            ))
        }
    }
}

/** What the menu of a picture does. */
private class PictureActions(val onWords: () -> Unit, val onReplace: () -> Unit, val onRemove: () -> Unit)

@Composable
private fun PictureMenu(isOpen: Boolean, onClose: () -> Unit, actions: PictureActions) =
    DropdownMenu(isOpen, onDismissRequest = onClose, containerColor = GhemotocTokens.colors.paper) {
        MenuLine(stringResource(Res.string.editor__pictureDialog__altLabel), onClose, onPick = actions.onWords)
        MenuLine(stringResource(Res.string.editor__picture__replace), onClose, onPick = actions.onReplace)
        MenuLine(stringResource(Res.string.editor__picture__remove), onClose, onPick = actions.onRemove)
    }

/** The photo sent a moment ago, or the picture as the account has it. */
@Composable
private fun PictureItself(part: EditorPart.Picture, tools: EditorTools) {
    val sent = tools.sentPictures[part.id]
    if (sent != null) DrawnPicture(sent, part.alt) else ChapterPicture(tools.pictureStates[part.id], part.alt, onReport = null)
}

/** A photo from this device, whole. */
@Composable
internal fun DrawnPicture(image: ImageBitmap, alt: String?, modifier: Modifier = Modifier) = Image(
    image,
    contentDescription = alt,
    modifier.widthIn(max = widestFor(Size(image.width.toFloat(), image.height.toFloat())))
        .fillMaxWidth()
        .clip(RoundedCornerShape(GhemotocRadii.card)),
    contentScale = ContentScale.FillWidth,
)

/** The line around the picture whose menu is open, a little outside it. */
@Composable
private fun Modifier.pictureMark(color: Color): Modifier {
    val space = GhemotocSpace.tiny
    return drawBehind {
        val gap = space.toPx()
        drawRoundRect(
            color,
            topLeft = Offset(-gap, -gap),
            size = Size(size.width + gap * 2, size.height + gap * 2),
            cornerRadius = CornerRadius(GhemotocRadii.card.toPx() + gap),
            style = Stroke(GhemotocFixed.lineThick.toPx()),
        )
    }
}
