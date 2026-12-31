/*
 * The look of a story's cover: five covers to pick from, the title font, and the way to Canva
 * (S1-E16-35; boards X21, X22 and W06).
 * Who calls it: step 3 of a new story, and the Cover window of Story settings.
 * What it calls next: the phone's photo picker, and StoryCover, which draws the covers.
 */
package tech.ghemotoc.ui.ownstory

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.decodeToImageBitmap
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.CoverKind
import tech.ghemotoc.core.database.CoverStyle
import tech.ghemotoc.core.database.CoverTitleFont
import tech.ghemotoc.data.ReadyPicture
import tech.ghemotoc.data.StoryCoverLook
import tech.ghemotoc.ui.components.ChoiceRows
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.WebsiteWindow
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.centered
import tech.ghemotoc.ui.covers.CoverChoice
import tech.ghemotoc.ui.covers.CoverSource
import tech.ghemotoc.ui.covers.CoverUpload
import tech.ghemotoc.ui.covers.StoryCover
import tech.ghemotoc.ui.covers.automaticPatterns
import tech.ghemotoc.ui.covers.coverFor
import tech.ghemotoc.ui.platform.PickedPhoto
import tech.ghemotoc.ui.platform.rememberPhotoPicker
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__onWebsite
import tech.ghemotoc.ui.resources.appOwnStory__canva
import tech.ghemotoc.ui.resources.appOwnStory__canvaLine
import tech.ghemotoc.ui.resources.appOwnStory__otherPicture
import tech.ghemotoc.ui.resources.common__pictures__failed__wrong_type
import tech.ghemotoc.ui.resources.writing__cover__look__fontLabel
import tech.ghemotoc.ui.resources.writing__cover__look__fonts__display
import tech.ghemotoc.ui.resources.writing__cover__look__fonts__hand
import tech.ghemotoc.ui.resources.writing__cover__look__fonts__reading
import tech.ghemotoc.ui.resources.writing__cover__look__fonts__sans
import tech.ghemotoc.ui.resources.writing__cover__look__styles__big_title
import tech.ghemotoc.ui.resources.writing__cover__look__styles__custom
import tech.ghemotoc.ui.resources.writing__cover__look__styles__initial
import tech.ghemotoc.ui.resources.writing__cover__look__styles__label
import tech.ghemotoc.ui.resources.writing__cover__look__styles__picture
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The story a cover is for.
 *
 * @property slug its address, or an empty text for a story that isn't made yet.
 * @property writer the name on the cover, from coverWriterName().
 */
internal data class CoverSubject(val storyId: String, val slug: String, val title: String, val writer: String)

/** The photo picked a moment ago. @property file what is sent. @property image the same, to draw. */
internal class PickedCover(val file: ReadyPicture, val image: ImageBitmap)

/** A cover being changed. @property picked a new photo, or null for the one in the account, if any. */
internal data class CoverDraft(val look: StoryCoverLook = StoryCoverLook(), val picked: PickedCover? = null)

/** True for the two looks made of the writer's own picture. */
internal val CoverStyle.isPicture: Boolean get() = this == CoverStyle.PICTURE || this == CoverStyle.CUSTOM

/**
 * The cover in another style.
 *
 * Only a drawn cover can have a big title or an initial, so a cover the app picked by itself becomes
 * a drawn one with the same colors.
 */
fun StoryCoverLook.inStyle(style: CoverStyle, storyId: String): StoryCoverLook = when {
    style.isPicture -> copy(kind = CoverKind.UPLOAD, style = style)
    design != null -> copy(kind = CoverKind.DRAWN, style = style)
    style == CoverStyle.LABEL -> copy(kind = CoverKind.AUTOMATIC, style = style)
    else -> {
        val pattern = automaticPatterns(storyId, count = 1).first()
        copy(
            kind = CoverKind.DRAWN,
            design = pattern.key,
            background = pattern.background.key,
            accent = pattern.accent.key,
            style = style,
        )
    }
}

/** How the cover of [subject] is drawn. */
internal fun CoverDraft.choiceFor(subject: CoverSubject): CoverChoice {
    val choice = coverFor(
        CoverSource(
            storyId = subject.storyId,
            isDrawn = look.kind == CoverKind.DRAWN,
            design = look.design,
            background = look.background,
            accent = look.accent,
            style = look.style.name.lowercase(),
            titleFont = look.titleFont.name.lowercase(),
        ),
    )
    if (look.kind != CoverKind.UPLOAD) return choice
    return choice.copy(upload = CoverUpload(subject.slug, look.style == CoverStyle.PICTURE, picked?.image))
}

/**
 * The covers to pick from, the title font and Canva.
 *
 * @param hasPicture true when the account has an uploaded picture for this story.
 * @param canvaPath the website's page where the cover can be made in Canva.
 */
@Composable
internal fun CoverFields(
    draft: CoverDraft,
    subject: CoverSubject,
    hasPicture: Boolean,
    canvaPath: String,
    onChange: (CoverDraft) -> Unit,
) {
    var isUnreadable by remember { mutableStateOf(false) }
    val pickPhoto = rememberCoverPicker { style, photo ->
        isUnreadable = photo == null
        if (photo != null) onChange(CoverDraft(draft.look.inStyle(style, subject.storyId), photo))
    }
    val canShowPicture = hasPicture || draft.picked != null
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.section)) {
        CoverTiles(draft, subject, canShowPicture) { style ->
            isUnreadable = false
            // Without a picture yet the photos open at once; closing them keeps the look there was.
            if (style.isPicture && !canShowPicture) pickPhoto(style) else onChange(draft.copy(look = draft.look.inStyle(style, subject.storyId)))
        }
        if (isUnreadable) ProblemLine(stringResource(Res.string.common__pictures__failed__wrong_type))
        if (draft.look.style.isPicture) {
            LinkButton(stringResource(Res.string.appOwnStory__otherPicture), { pickPhoto(draft.look.style) })
        }
        CoverRows(draft, canvaPath, onChange)
    }
}

/** Opens the photos for a style. @param onPicked gets null for a file the phone can't read. */
@Composable
private fun rememberCoverPicker(onPicked: (CoverStyle, PickedCover?) -> Unit): (CoverStyle) -> Unit {
    var wanted by rememberSaveable { mutableStateOf(CoverStyle.PICTURE) }
    val scope = rememberCoroutineScope()
    val tell by rememberUpdatedState(onPicked)
    val open = rememberPhotoPicker { photo ->
        scope.launch {
            val picked = when (photo) {
                PickedPhoto.NotReadable -> null
                is PickedPhoto.Ready -> drawable(photo.picture)
            }
            tell(wanted, picked)
        }
    }
    return { style ->
        wanted = style
        open()
    }
}

/** The photo with its drawing, or null when the file is damaged. */
private suspend fun drawable(picture: ReadyPicture): PickedCover? = withContext(Dispatchers.Default) {
    runCatching { PickedCover(picture, picture.jpeg.decodeToImageBitmap()) }.getOrNull()
}

/** The title font and Canva. */
@Composable
private fun CoverRows(draft: CoverDraft, canvaPath: String, onChange: (CoverDraft) -> Unit) {
    var showsFonts by rememberSaveable { mutableStateOf(false) }
    var showsCanva by rememberSaveable { mutableStateOf(false) }
    val fontLabel = stringResource(Res.string.writing__cover__look__fontLabel)
    val canva = stringResource(Res.string.appOwnStory__canva)
    SettingsGroup {
        // The font of a picture's label is always Literata, and a picture alone has no title.
        if (!draft.look.style.isPicture) {
            row { SettingRow(fontLabel, { showsFonts = true }, value = stringResource(draft.look.titleFont.word)) }
        }
        row { SettingRow(canva, { showsCanva = true }, value = stringResource(Res.string.appAtlas__onWebsite)) }
    }
    if (showsFonts) {
        WindowPage(fontLabel, onClose = { showsFonts = false }) {
            ChoiceRows(CoverTitleFont.entries, draft.look.titleFont, nameOf = { stringResource(it.word) }) {
                onChange(draft.copy(look = draft.look.copy(titleFont = it)))
                showsFonts = false
            }
        }
    }
    if (showsCanva) WebsiteWindow(canva, stringResource(Res.string.appOwnStory__canvaLine), canvaPath) { showsCanva = false }
}

/** The five looks beside each other; a narrow phone puts the last one on a second line. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun CoverTiles(draft: CoverDraft, subject: CoverSubject, canShowPicture: Boolean, onPick: (CoverStyle) -> Unit) {
    FlowRow(
        Modifier.selectableGroup(),
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
    ) {
        CoverStyle.entries.forEach { style ->
            val isPicked = style == draft.look.style
            CoverTile(stringResource(style.word), isPicked, onPick = { onPick(style) }) {
                if (style.isPicture && !canShowPicture) {
                    NoPictureYet()
                } else {
                    val shown = draft.copy(look = draft.look.inStyle(style, subject.storyId))
                    StoryCover(subject.title, subject.writer, shown.choiceFor(subject), GhemotocSize.coverTile)
                }
            }
        }
    }
}

/** One look with its name; the picked one has a ring and a tick. */
@Composable
private fun CoverTile(name: String, isPicked: Boolean, onPick: () -> Unit, cover: @Composable () -> Unit) {
    val colors = GhemotocTokens.colors
    Column(
        Modifier
            // As wide as the longest word under it, so large text never breaks a word.
            .widthIn(min = GhemotocSize.coverTile)
            .width(IntrinsicSize.Min)
            .selectable(selected = isPicked, role = Role.RadioButton, onClick = onPick)
            // Room for the mark of the picked look, which sticks out above the cover.
            .padding(top = GhemotocSpace.small),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Box(Modifier.width(GhemotocSize.coverTile).then(if (isPicked) Modifier.pickedRing(colors.chipOn) else Modifier)) {
            cover()
            if (isPicked) {
                Box(
                    Modifier
                        .align(Alignment.TopEnd)
                        .offset(x = GhemotocSpace.small, y = -GhemotocSpace.small)
                        .size(GhemotocSize.pickMark)
                        .background(colors.chipOn, CircleShape),
                    contentAlignment = Alignment.Center,
                ) {
                    Icon(GhemotocIcons.Check, contentDescription = null, Modifier.size(GhemotocSize.iconSmall), tint = colors.chipOnText)
                }
            }
        }
        Text(
            name,
            Modifier.padding(top = GhemotocSpace.medium),
            style = GhemotocText.meta.centered().copy(fontWeight = if (isPicked) FontWeight.SemiBold else FontWeight.Normal),
            color = colors.heading,
        )
    }
}

/** The ring, a little outside the cover. */
@Composable
private fun Modifier.pickedRing(color: Color): Modifier {
    val outside = GhemotocSpace.tiny
    val line = GhemotocFixed.lineThick
    return drawBehind {
        val gap = outside.toPx()
        drawRoundRect(
            color,
            topLeft = Offset(-gap, -gap),
            size = Size(size.width + 2 * gap, size.height + 2 * gap),
            cornerRadius = CornerRadius(GhemotocRadii.field.toPx()),
            style = Stroke(line.toPx()),
        )
    }
}

/** Stands for a picture nobody has picked yet. */
@Composable
private fun NoPictureYet() {
    val colors = GhemotocTokens.colors
    val shape = RoundedCornerShape(GhemotocRadii.cover)
    Box(
        Modifier
            .width(GhemotocSize.coverTile)
            .aspectRatio(COVER_SHAPE)
            .background(colors.panel, shape)
            .border(GhemotocFixed.line, colors.controlBorder, shape),
        contentAlignment = Alignment.Center,
    ) { Icon(GhemotocIcons.Picture, contentDescription = null, tint = colors.meta) }
}

/** Every cover is 2 wide and 3 tall. */
private const val COVER_SHAPE = 2f / 3f

/** "Label", "Big title" and the other looks. */
internal val CoverStyle.word: StringResource
    get() = when (this) {
        CoverStyle.LABEL -> Res.string.writing__cover__look__styles__label
        CoverStyle.BIG_TITLE -> Res.string.writing__cover__look__styles__big_title
        CoverStyle.INITIAL -> Res.string.writing__cover__look__styles__initial
        CoverStyle.PICTURE -> Res.string.writing__cover__look__styles__picture
        CoverStyle.CUSTOM -> Res.string.writing__cover__look__styles__custom
    }

/** The name of a title font. */
private val CoverTitleFont.word: StringResource
    get() = when (this) {
        CoverTitleFont.READING -> Res.string.writing__cover__look__fonts__reading
        CoverTitleFont.DISPLAY -> Res.string.writing__cover__look__fonts__display
        CoverTitleFont.SANS -> Res.string.writing__cover__look__fonts__sans
        CoverTitleFont.HAND -> Res.string.writing__cover__look__fonts__hand
    }
