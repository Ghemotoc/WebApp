/*
 * The sheet that sets the text's size, the page and the font (APPS-HUB-3; board B04), and the sheet
 * a footnote opens in.
 * Who calls it: ReaderPage.
 * What it calls next: ReadingChoices, so the page behind the sheet changes at once.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Slider
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlin.math.roundToInt
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.SectionHeading
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appReader__font
import tech.ghemotoc.ui.resources.appReader__page
import tech.ghemotoc.ui.resources.appReader__pages__night
import tech.ghemotoc.ui.resources.appReader__pages__paper
import tech.ghemotoc.ui.resources.appReader__pages__white
import tech.ghemotoc.ui.resources.appReader__text
import tech.ghemotoc.ui.resources.appReader__textSize
import tech.ghemotoc.ui.resources.reading__footnote__heading
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocLightColors
import tech.ghemotoc.ui.theme.GhemotocNightColors
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The names of the two fonts: proper names, the same in every language. */
private val fontNames = mapOf(StoryFont.LITERATA to "Literata", StoryFont.INTER to "Inter")

/** The colour behind the words for each page. */
internal fun pageColourOf(page: PageColour): Color = when (page) {
    PageColour.PAPER -> GhemotocLightColors.storyPaper
    PageColour.WHITE -> GhemotocLightColors.readingPaperWhite
    PageColour.NIGHT -> GhemotocNightColors.storyPaper
}

/** Text size, page and font. Every change shows on the page at once, so there is nothing to save. */
@Composable
internal fun TextSheet(choices: TextChoices, isPhoneDark: Boolean, onChange: ((TextChoices) -> TextChoices) -> Unit, onClose: () -> Unit) {
    ReaderSheet(onClose) {
        SectionHeading(stringResource(Res.string.appReader__text))
        SizeSlider(choices.size) { size -> onChange { it.copy(size = size) } }
        ChoiceGroup(Res.string.appReader__page) {
            PageColour.entries.forEach { page ->
                PageTile(page, choices.shownPage(isPhoneDark) == page, Modifier.weight(1f)) { onChange { it.copy(page = page) } }
            }
        }
        ChoiceGroup(Res.string.appReader__font) {
            StoryFont.entries.forEach { font ->
                FontTile(font, choices.font == font, Modifier.weight(1f)) { onChange { it.copy(font = font) } }
            }
        }
    }
}

/** A note from the writer, or from the classic's editor. */
@Composable
internal fun FootnoteSheet(footnote: TextRun.Footnote, look: TextLook, onClose: () -> Unit) {
    ReaderSheet(onClose) {
        SectionHeading(stringResource(Res.string.reading__footnote__heading, footnote.number))
        val runs = remember(footnote) { inlineRuns(footnote.note, FootnoteCounter()) }
        RunsText(runs, look, style = look.body.copy(color = GhemotocTokens.colors.body))
    }
}

/** The sheet itself: it closes by swiping down, tapping outside or Back. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun ReaderSheet(onClose: () -> Unit, content: @Composable ColumnScope.() -> Unit) {
    ModalBottomSheet(
        onDismissRequest = onClose,
        sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true),
        containerColor = GhemotocTokens.colors.paper,
    ) {
        Column(
            Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).padding(start = 20.dp, end = 20.dp, bottom = 24.dp),
            verticalArrangement = Arrangement.spacedBy(20.dp),
            content = content,
        )
    }
}

/** A small A, the slider and a large A. */
@Composable
private fun SizeSlider(size: Int, onSize: (Int) -> Unit) {
    val spokenName = stringResource(Res.string.appReader__textSize)
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        LetterA(16)
        Slider(
            value = size.toFloat(),
            onValueChange = { onSize(it.roundToInt()) },
            modifier = Modifier.weight(1f).semantics {
                contentDescription = spokenName
                stateDescription = size.toString()
            },
            valueRange = TEXT_SIZES.first.toFloat()..TEXT_SIZES.last.toFloat(),
            steps = TEXT_SIZES.last - TEXT_SIZES.first - 1,
        )
        LetterA(28)
    }
}

/** The letter at one end of the slider; the slider itself is named for screen readers. */
@Composable
private fun LetterA(size: Int) {
    Text(
        "A",
        Modifier.clearAndSetSemantics { },
        style = MaterialTheme.typography.titleMedium.copy(fontSize = size.sp, lineHeight = (size + 4).sp),
        color = GhemotocTokens.colors.heading,
    )
}

/** A name and its choices side by side, of which one is picked. */
@Composable
private fun ChoiceGroup(name: StringResource, choices: @Composable RowScope.() -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text(
            stringResource(name),
            Modifier.semantics { heading() },
            style = MaterialTheme.typography.titleSmall,
            color = GhemotocTokens.colors.heading,
        )
        Row(Modifier.fillMaxWidth().selectableGroup(), horizontalArrangement = Arrangement.spacedBy(12.dp), content = choices)
    }
}

/** A page's own colour with its name on it. */
@Composable
private fun PageTile(page: PageColour, isPicked: Boolean, modifier: Modifier, onPick: () -> Unit) {
    val name = when (page) {
        PageColour.PAPER -> Res.string.appReader__pages__paper
        PageColour.WHITE -> Res.string.appReader__pages__white
        PageColour.NIGHT -> Res.string.appReader__pages__night
    }
    val ink = if (page == PageColour.NIGHT) GhemotocNightColors.storyInk else GhemotocLightColors.storyInk
    ChoiceTile(stringResource(name), isPicked, pageColourOf(page), ink, modifier, onPick)
}

/** A font's name, written in the font. */
@Composable
private fun FontTile(font: StoryFont, isPicked: Boolean, modifier: Modifier, onPick: () -> Unit) {
    val colors = GhemotocTokens.colors
    val family = if (font == StoryFont.LITERATA) GhemotocTokens.fonts.story else GhemotocTokens.fonts.body
    ChoiceTile(fontNames.getValue(font), isPicked, colors.paper, colors.heading, modifier, onPick) { it.copy(fontFamily = family) }
}

/** One choice; the picked one has a tick as well as a heavier edge, so colour isn't its only sign. */
@Composable
private fun ChoiceTile(
    words: String,
    isPicked: Boolean,
    background: Color,
    ink: Color,
    modifier: Modifier,
    onPick: () -> Unit,
    font: (TextStyle) -> TextStyle = { it },
) {
    val shape = RoundedCornerShape(GhemotocRadii.field)
    val colors = GhemotocTokens.colors
    val edge = if (isPicked) BorderStroke(2.dp, colors.heading) else BorderStroke(1.dp, colors.controlBorder)
    Row(
        modifier.clip(shape).background(background).border(edge, shape)
            .selectable(selected = isPicked, role = Role.RadioButton, onClick = onPick)
            .heightIn(min = 56.dp).padding(horizontal = 8.dp, vertical = 12.dp),
        horizontalArrangement = Arrangement.spacedBy(6.dp, Alignment.CenterHorizontally),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        if (isPicked) Icon(GhemotocIcons.Check, null, Modifier.size(16.dp), tint = ink)
        Text(words, style = font(MaterialTheme.typography.labelLarge), color = ink, textAlign = TextAlign.Center)
    }
}
