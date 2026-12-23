/*
 * The sheet that sets the text's size, the page and the font (APPS-HUB-3; board B04), and the sheet
 * a footnote opens in.
 * Who calls it: ReaderPage.
 * What it calls next: the shared reading settings, so the page behind the sheet changes at once.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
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
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalWindowInfo
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.style.TextAlign
import kotlin.math.roundToInt
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.ReadingFont
import tech.ghemotoc.core.database.ReadingPaper
import tech.ghemotoc.core.rules.LARGEST_TEXT_SIZE
import tech.ghemotoc.core.rules.SMALLEST_TEXT_SIZE
import tech.ghemotoc.data.ReadingSettings
import tech.ghemotoc.data.ReadingSettingsChange
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.SectionHeading
import tech.ghemotoc.ui.reading.fontName
import tech.ghemotoc.ui.reading.fontsInOrder
import tech.ghemotoc.ui.reading.paperColours
import tech.ghemotoc.ui.reading.paperName
import tech.ghemotoc.ui.reading.readingFontFamily
import tech.ghemotoc.ui.reading.readingTextSize
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appReader__text
import tech.ghemotoc.ui.resources.readingSettings__settings__paper
import tech.ghemotoc.ui.resources.readingSettings__settings__saveFailed
import tech.ghemotoc.ui.resources.readingSettings__settings__textSize
import tech.ghemotoc.ui.resources.readingSettings__settings__typeface
import tech.ghemotoc.ui.resources.reading__footnote__heading
import tech.ghemotoc.ui.resources.settingsReading__chapters__heading
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTheme
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Two choices a line, so each name fits at large text. */
private const val CHOICES_IN_A_LINE = 2

/** What the sheet can do. @property openMore Settings › How chapters look, with the rest of the choices. */
internal class TextSheetActions(
    val pickPaper: (ReadingPaper) -> Unit,
    val change: (ReadingSettingsChange) -> Unit,
    val openMore: () -> Unit,
    val close: () -> Unit,
)

/**
 * Text size, paper and font. Every change shows on the page at once and saves itself.
 *
 * @param settings what the page shows now.
 * @param isPhoneDark the phone's own dark mode, which darkens every paper.
 * @param couldNotSave the last change is on the page but not kept yet.
 */
@Composable
internal fun TextSheet(
    settings: ReadingSettings,
    isPhoneDark: Boolean,
    couldNotSave: Boolean,
    actions: TextSheetActions,
) {
    val windowWidth = with(LocalDensity.current) { LocalWindowInfo.current.containerSize.width.toDp() }
    val size = readingTextSize(settings, LocalDensity.current.fontScale, windowWidth)
    ReaderSheet(actions.close) {
        SectionHeading(stringResource(Res.string.appReader__text))
        if (couldNotSave) ProblemLine(stringResource(Res.string.readingSettings__settings__saveFailed))
        SizeSlider(size) { picked -> actions.change { it.copy(textSize = picked) } }
        ChoiceGroup(Res.string.readingSettings__settings__paper, ReadingPaper.entries) { paper, modifier ->
            // Each tile is the page it gives, so it keeps the phone's colours whatever is open now.
            GhemotocTheme(night = isPhoneDark) {
                PaperTile(paper, settings.paper == paper, modifier) { actions.pickPaper(paper) }
            }
        }
        ChoiceGroup(Res.string.readingSettings__settings__typeface, fontsInOrder) { font, modifier ->
            FontTile(font, settings.font == font, modifier) { actions.change { it.copy(font = font) } }
        }
        LinkButton(stringResource(Res.string.settingsReading__chapters__heading), actions.openMore)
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
            Modifier
                .fillMaxWidth()
                .verticalScroll(rememberScrollState())
                .padding(start = GhemotocSpace.sheetEdgeWide, end = GhemotocSpace.sheetEdgeWide, bottom = GhemotocSpace.sheetFoot),
            verticalArrangement = Arrangement.spacedBy(GhemotocSpace.wide),
            content = content,
        )
    }
}

/** A small A, the slider and a large A. */
@Composable
private fun SizeSlider(size: Int, onSize: (Int) -> Unit) {
    val spokenName = stringResource(Res.string.readingSettings__settings__textSize)
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        LetterA(GhemotocText.letterSmall)
        Slider(
            value = size.toFloat(),
            onValueChange = { onSize(it.roundToInt()) },
            modifier = Modifier.weight(1f).semantics {
                contentDescription = spokenName
                stateDescription = size.toString()
            },
            valueRange = SMALLEST_TEXT_SIZE.toFloat()..LARGEST_TEXT_SIZE.toFloat(),
            steps = LARGEST_TEXT_SIZE - SMALLEST_TEXT_SIZE - 1,
        )
        LetterA(GhemotocText.letterLarge)
    }
}

/** The letter at one end of the slider; the slider itself is named for screen readers. */
@Composable
private fun LetterA(style: TextStyle) {
    Text(
        "A",
        Modifier.clearAndSetSemantics { },
        style = style,
        color = GhemotocTokens.colors.heading,
    )
}

/** A name and its choices, [CHOICES_IN_A_LINE] a line, of which one is picked. */
@Composable
private fun <Choice> ChoiceGroup(
    name: StringResource,
    choices: List<Choice>,
    tile: @Composable (Choice, Modifier) -> Unit,
) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        Text(
            stringResource(name),
            Modifier.semantics { heading() },
            style = GhemotocText.label,
            color = GhemotocTokens.colors.heading,
        )
        Column(Modifier.selectableGroup(), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
            choices.chunked(CHOICES_IN_A_LINE).forEach { line ->
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
                    line.forEach { tile(it, Modifier.weight(1f)) }
                }
            }
        }
    }
}

/** A paper's own colour with its name on it. */
@Composable
private fun PaperTile(paper: ReadingPaper, isPicked: Boolean, modifier: Modifier, onPick: () -> Unit) {
    val colours = paperColours(paper)
    ChoiceTile(stringResource(paperName(paper)), isPicked, colours.page, colours.words, modifier, onPick)
}

/** A font's name, written in the font. */
@Composable
private fun FontTile(font: ReadingFont, isPicked: Boolean, modifier: Modifier, onPick: () -> Unit) {
    val colors = GhemotocTokens.colors
    val family = readingFontFamily(font, GhemotocTokens.fonts)
    ChoiceTile(stringResource(fontName(font)), isPicked, colors.paper, colors.heading, modifier, onPick) {
        it.copy(fontFamily = family)
    }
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
    val edge =
        if (isPicked) BorderStroke(GhemotocFixed.lineThick, colors.heading) else BorderStroke(GhemotocFixed.line, colors.controlBorder)
    Row(
        modifier.clip(shape).background(background).border(edge, shape)
            .selectable(selected = isPicked, role = Role.RadioButton, onClick = onPick)
            .heightIn(min = GhemotocSize.choice).padding(horizontal = GhemotocSpace.small, vertical = GhemotocSpace.medium),
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.labelToField, Alignment.CenterHorizontally),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        if (isPicked) Icon(GhemotocIcons.Check, null, Modifier.size(GhemotocSize.iconSmall), tint = ink)
        Text(words, style = font(GhemotocText.label), color = ink, textAlign = TextAlign.Center)
    }
}
