/*
 * One picture inside a chapter (APPS-PIC-1; the website's
 * src/features/pictures/components/ChapterPicture.tsx, story S1-E3-09).
 * Cook view shows a step's photo with PlainPicture, without the boxes and Report.
 * Who calls it: the reader, where the chapter's text holds `![alt](picture:<ID>)`, with that ID's
 * entry in ChapterAnswer.pictures. pictureIdFromAddress() in :shared:core reads the ID.
 * What it calls next: PictureRepository for the file's address and LoadedPicture for the file.
 */
package tech.ghemotoc.ui.pictures

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.geometry.isSpecified
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.PictureStateAnswer
import tech.ghemotoc.data.PictureView
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStates__pictureNotLoaded
import tech.ghemotoc.ui.resources.appStates__tryAgain
import tech.ghemotoc.ui.resources.common__actions__report
import tech.ghemotoc.ui.resources.common__pictures__chapter__beingChecked
import tech.ghemotoc.ui.resources.common__pictures__chapter__beingCheckedNote
import tech.ghemotoc.ui.resources.common__pictures__chapter__figureLabel
import tech.ghemotoc.ui.resources.common__pictures__chapter__removed
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The picture, or the box that stands in its place.
 *
 * @param picture its entry in ChapterAnswer.pictures; null when the answer left it out.
 * @param alt the writer's alt text.
 * @param onReport opens the report sheet for it (CLAUDE.md rule 6). Null only in a writer's own
 *   preview, where there is nothing to report. It is offered only under a picture that shows.
 * @param tallest the most height it may take, for a photo under a step.
 */
@Composable
fun ChapterPicture(
    picture: PictureStateAnswer?,
    alt: String,
    onReport: (() -> Unit)?,
    modifier: Modifier = Modifier,
    tallest: Dp = Dp.Infinity,
) {
    val pictures = LocalGhemotocBackend.current.pictures
    // Try again counts up: a new count asks for the address and downloads the file afresh.
    var tries by remember(picture) { mutableIntStateOf(0) }
    Box(modifier.fillMaxWidth(), contentAlignment = Alignment.TopCenter) {
        key(picture, tries) {
            when (val answer = rememberPictureAnswer(picture to tries) { pictures.view(picture) }) {
                PictureAnswer.Asking -> LoadingBox()
                PictureAnswer.Failed -> NotLoadedBox(alt, onTryAgain = { tries += 1 })
                is PictureAnswer.Known -> KnownPicture(answer.view, alt, onReport, tallest) { tries += 1 }
            }
        }
    }
}

/** What the database said about the picture. */
@Composable
private fun KnownPicture(view: PictureView?, alt: String, onReport: (() -> Unit)?, tallest: Dp, onTryAgain: () -> Unit) {
    when (view) {
        is PictureView.Shown -> ShownPicture(view, alt, onReport, tallest, onTryAgain)
        PictureView.Removed -> WordsBox(stringResource(Res.string.common__pictures__chapter__removed))
        PictureView.BeingChecked, null -> WordsBox(
            title = stringResource(Res.string.common__pictures__chapter__beingChecked),
            note = stringResource(Res.string.common__pictures__chapter__beingCheckedNote),
        )
    }
}

/** The picture with Report under it. */
@Composable
private fun ShownPicture(
    view: PictureView.Shown,
    alt: String,
    onReport: (() -> Unit)?,
    tallest: Dp,
    onTryAgain: () -> Unit,
) {
    var size by remember { mutableStateOf<Size?>(null) }
    var hasFailed by remember { mutableStateOf(false) }
    if (hasFailed) {
        NotLoadedBox(alt, onTryAgain)
        return
    }
    val colors = GhemotocTokens.colors
    val shape = RoundedCornerShape(GhemotocRadii.card)
    // A quiet box holds the place until the picture is there, so the text jumps once at most.
    val place = if (size == null) Modifier.heightIn(min = GhemotocSize.pictureBox).background(colors.skeleton, shape) else Modifier
    Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
        LoadedPicture(
            picture = view,
            description = alt,
            contentScale = ContentScale.FillWidth,
            onLoaded = { size = it },
            // A repeat that fails keeps the picture that is already there.
            onFailed = { if (size == null) hasFailed = true },
            modifier = Modifier.widthIn(max = widestFor(size, tallest)).fillMaxWidth().then(place).clip(shape),
        )
        if (onReport != null && size != null) {
            LinkButton(stringResource(Res.string.common__actions__report), onReport, Modifier.align(Alignment.End))
        }
    }
}

/**
 * A picture alone, for a page that is a tool: nothing stands in its place while it loads or when it
 * can't be shown.
 *
 * @param tallest the most height it may take, so the buttons stay in sight.
 */
@Composable
internal fun PlainPicture(picture: PictureStateAnswer?, alt: String, tallest: Dp) {
    val pictures = LocalGhemotocBackend.current.pictures
    val answer = rememberPictureAnswer(picture ?: return) { pictures.view(picture) }
    val view = (answer as? PictureAnswer.Known)?.view as? PictureView.Shown ?: return
    var size by remember(picture) { mutableStateOf<Size?>(null) }
    var hasFailed by remember(picture) { mutableStateOf(false) }
    if (hasFailed) return
    LoadedPicture(
        picture = view,
        description = alt,
        contentScale = ContentScale.FillWidth,
        onLoaded = { size = it },
        onFailed = { if (size == null) hasFailed = true },
        modifier = Modifier.widthIn(max = widestFor(size, tallest)).fillMaxWidth().clip(RoundedCornerShape(GhemotocRadii.card)),
    )
}

/**
 * A picture fills the line but never grows past its own size, one dp a pixel, as on the website.
 *
 * @param tallest the most height it may take; a tall photo gets narrower to stay under it.
 */
fun widestFor(size: Size?, tallest: Dp = Dp.Infinity): Dp {
    if (size == null || !size.isSpecified || size.width <= 0f || size.height <= 0f) return Dp.Infinity
    return minOf(size.width.dp, tallest * (size.width / size.height))
}

/** The place of a picture that is on its way. */
@Composable
private fun LoadingBox() {
    val label = stringResource(Res.string.common__pictures__chapter__figureLabel)
    Box(
        Modifier
            .fillMaxWidth()
            .heightIn(min = GhemotocSize.pictureBox)
            .background(GhemotocTokens.colors.skeleton, RoundedCornerShape(GhemotocRadii.card))
            .semantics { contentDescription = label },
    )
}

/** The picture didn't arrive: its alt text still says what it shows. */
@Composable
private fun NotLoadedBox(alt: String, onTryAgain: () -> Unit) {
    WordsBox(stringResource(Res.string.appStates__pictureNotLoaded), alt) {
        LinkButton(stringResource(Res.string.appStates__tryAgain), onTryAgain)
    }
}

/** A quiet box with a line, a note under it and maybe a button. */
@Composable
private fun WordsBox(title: String, note: String? = null, button: (@Composable () -> Unit)? = null) {
    val colors = GhemotocTokens.colors
    Column(
        Modifier
            .fillMaxWidth()
            .heightIn(min = GhemotocSize.pictureBox)
            .background(colors.surface, RoundedCornerShape(GhemotocRadii.card))
            .padding(horizontal = GhemotocSpace.section, vertical = GhemotocSpace.huge),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny, Alignment.CenterVertically),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Text(title, style = GhemotocText.label, color = colors.heading, textAlign = TextAlign.Center)
        if (!note.isNullOrBlank()) {
            Text(note, style = GhemotocText.body, color = colors.meta, textAlign = TextAlign.Center)
        }
        if (button != null) button()
    }
}
