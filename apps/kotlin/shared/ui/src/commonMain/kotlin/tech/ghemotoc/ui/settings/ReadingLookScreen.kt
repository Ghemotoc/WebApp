/*
 * Settings › How chapters look (APPS-ME-1; board J34, story S1-E4-02 on the website).
 * Who calls it: SettingsPartScreen.
 * What it calls next: ReadingSettingsKeeper, the same settings as Aa in the reader, so a change
 * here shows there at once.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Slider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalWindowInfo
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import kotlin.math.roundToInt
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.ReadingFont
import tech.ghemotoc.core.database.ReadingLineSpacing
import tech.ghemotoc.core.database.ReadingLineWidth
import tech.ghemotoc.core.database.ReadingPaper
import tech.ghemotoc.core.rules.LARGEST_TEXT_SIZE
import tech.ghemotoc.core.rules.SMALLEST_TEXT_SIZE
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ReadingSettings
import tech.ghemotoc.data.ReadingSettingsChange
import tech.ghemotoc.data.TimeLeftPlace
import tech.ghemotoc.ui.components.ChoiceGroup
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.SectionHeading
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.reading.paperColours
import tech.ghemotoc.ui.reading.readingTextSize
import tech.ghemotoc.ui.reading.readingTextStyle
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.readingSettings__settings__followDevice
import tech.ghemotoc.ui.resources.readingSettings__settings__lineSpacing
import tech.ghemotoc.ui.resources.readingSettings__settings__lineWidth
import tech.ghemotoc.ui.resources.readingSettings__settings__paper
import tech.ghemotoc.ui.resources.readingSettings__settings__papers__black
import tech.ghemotoc.ui.resources.readingSettings__settings__papers__grey
import tech.ghemotoc.ui.resources.readingSettings__settings__papers__sepia
import tech.ghemotoc.ui.resources.readingSettings__settings__papers__white
import tech.ghemotoc.ui.resources.readingSettings__settings__saveFailed
import tech.ghemotoc.ui.resources.readingSettings__settings__spacings__compact
import tech.ghemotoc.ui.resources.readingSettings__settings__spacings__normal
import tech.ghemotoc.ui.resources.readingSettings__settings__spacings__wide
import tech.ghemotoc.ui.resources.readingSettings__settings__textSize
import tech.ghemotoc.ui.resources.readingSettings__settings__textSizeFromDevice
import tech.ghemotoc.ui.resources.readingSettings__settings__textSizeValue
import tech.ghemotoc.ui.resources.readingSettings__settings__timeLeft
import tech.ghemotoc.ui.resources.readingSettings__settings__timeLeftBar
import tech.ghemotoc.ui.resources.readingSettings__settings__timeLeftHint
import tech.ghemotoc.ui.resources.readingSettings__settings__timeLeftPage
import tech.ghemotoc.ui.resources.readingSettings__settings__typeface
import tech.ghemotoc.ui.resources.readingSettings__settings__typefaces__atkinson_hyperlegible
import tech.ghemotoc.ui.resources.readingSettings__settings__typefaces__dyslexia_friendly
import tech.ghemotoc.ui.resources.readingSettings__settings__typefaces__sans
import tech.ghemotoc.ui.resources.readingSettings__settings__typefaces__serif
import tech.ghemotoc.ui.resources.readingSettings__settings__widths__medium
import tech.ghemotoc.ui.resources.readingSettings__settings__widths__narrow
import tech.ghemotoc.ui.resources.readingSettings__settings__widths__wide
import tech.ghemotoc.ui.resources.settingsReading__chapters__heading
import tech.ghemotoc.ui.resources.settingsReading__chapters__intro
import tech.ghemotoc.ui.resources.settingsReading__chapters__preview
import tech.ghemotoc.ui.resources.settingsReading__chapters__previewText
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Steps between the smallest and the largest size, for the slider's stops. */
private const val STOPS_BETWEEN = LARGEST_TEXT_SIZE - SMALLEST_TEXT_SIZE - 1

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun ReadingLookScreen(modifier: Modifier) {
    val keeper = LocalGhemotocBackend.current.readingSettings
    val state by keeper.state.collectAsStateWithLifecycle()
    val title = stringResource(Res.string.settingsReading__chapters__heading)
    SettingsFrame(title, modifier) {
        PageText(stringResource(Res.string.settingsReading__chapters__intro))
        when {
            state.isLoaded -> {
                if (state.couldNotSave) ProblemLine(stringResource(Res.string.readingSettings__settings__saveFailed))
                LookControls(state.settings, keeper::change)
            }
            state.couldNotLoad -> CouldNotLoad(DataProblem.Unknown, failedTries = 0, onTryAgain = keeper::tryAgain)
            else -> LoadingPlaceholder(title) { SettingsSkeleton() }
        }
    }
}

/** The preview, then every choice. */
@Composable
private fun LookControls(settings: ReadingSettings, onChange: (ReadingSettingsChange) -> Unit) {
    // The preview and the slider both need the window's width: small windows start with smaller text.
    val windowWidth = with(LocalDensity.current) { LocalWindowInfo.current.containerSize.width.toDp() }
    Column(verticalArrangement = Arrangement.spacedBy(24.dp)) {
        Preview(settings, windowWidth)
        ChoiceGroup(
            stringResource(Res.string.readingSettings__settings__paper),
            ReadingPaper.entries,
            settings.paper,
            { stringResource(paperName(it)) },
            onPick = { paper -> onChange { it.copy(paper = paper) } },
        )
        ChoiceGroup(
            stringResource(Res.string.readingSettings__settings__typeface),
            fontsInOrder,
            settings.font,
            { stringResource(fontName(it)) },
            onPick = { font -> onChange { it.copy(font = font) } },
        )
        TextSize(settings, windowWidth, onChange)
        SpacingAndWidth(settings, onChange)
        ChoiceGroup(
            stringResource(Res.string.readingSettings__settings__timeLeft),
            TimeLeftPlace.entries,
            settings.timeLeft,
            { stringResource(timeLeftName(it)) },
            onPick = { place -> onChange { it.copy(timeLeft = place) } },
            hint = stringResource(Res.string.readingSettings__settings__timeLeftHint),
        )
    }
}

/** Two lines of a chapter in the chosen look. */
@Composable
private fun Preview(settings: ReadingSettings, windowWidth: Dp) {
    val paper = paperColours(settings.paper)
    val shape = RoundedCornerShape(GhemotocRadii.card)
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        SectionHeading(stringResource(Res.string.settingsReading__chapters__preview))
        Text(
            stringResource(Res.string.settingsReading__chapters__previewText),
            Modifier
                .fillMaxWidth()
                .background(paper.page, shape)
                .border(1.dp, GhemotocTokens.colors.border, shape)
                .padding(16.dp),
            style = readingTextStyle(settings, windowWidth),
            color = paper.words,
        )
    }
}

/** The slider, and the switch that follows the phone's own text size. */
@Composable
private fun TextSize(settings: ReadingSettings, windowWidth: Dp, onChange: (ReadingSettingsChange) -> Unit) {
    val size = readingTextSize(settings, LocalDensity.current.fontScale, windowWidth)
    val isFromDevice = settings.textSize == null
    val label = stringResource(Res.string.readingSettings__settings__textSize)
    val value = stringResource(
        if (isFromDevice) {
            Res.string.readingSettings__settings__textSizeFromDevice
        } else {
            Res.string.readingSettings__settings__textSizeValue
        },
        size,
    )
    Column {
        SectionHeading(label)
        HintLine(value, Modifier.clearAndSetSemantics { })
        Slider(
            value = size.toFloat(),
            onValueChange = { picked -> onChange { it.copy(textSize = picked.roundToInt()) } },
            Modifier.fillMaxWidth().semantics {
                contentDescription = label
                stateDescription = value
            },
            valueRange = SMALLEST_TEXT_SIZE.toFloat()..LARGEST_TEXT_SIZE.toFloat(),
            steps = STOPS_BETWEEN,
        )
        SwitchRow(
            stringResource(Res.string.readingSettings__settings__followDevice),
            hint = null,
            isOn = isFromDevice,
            // Turned off, the text keeps the size it has now, so nothing jumps.
            onChange = { follows -> onChange { it.copy(textSize = if (follows) null else size) } },
        )
    }
}

/** How far apart the lines are and how wide the column is. */
@Composable
private fun SpacingAndWidth(settings: ReadingSettings, onChange: (ReadingSettingsChange) -> Unit) {
    ChoiceGroup(
        stringResource(Res.string.readingSettings__settings__lineSpacing),
        ReadingLineSpacing.entries,
        settings.lineSpacing,
        { stringResource(spacingName(it)) },
        onPick = { spacing -> onChange { it.copy(lineSpacing = spacing) } },
    )
    ChoiceGroup(
        stringResource(Res.string.readingSettings__settings__lineWidth),
        ReadingLineWidth.entries,
        settings.lineWidth,
        { stringResource(widthName(it)) },
        onPick = { width -> onChange { it.copy(lineWidth = width) } },
    )
}

/** The website's order: the usual story font first. */
private val fontsInOrder = listOf(
    ReadingFont.SERIF,
    ReadingFont.SANS,
    ReadingFont.DYSLEXIA_FRIENDLY,
    ReadingFont.ATKINSON_HYPERLEGIBLE,
)

private fun paperName(paper: ReadingPaper): StringResource = when (paper) {
    ReadingPaper.WHITE -> Res.string.readingSettings__settings__papers__white
    ReadingPaper.SEPIA -> Res.string.readingSettings__settings__papers__sepia
    ReadingPaper.GREY -> Res.string.readingSettings__settings__papers__grey
    ReadingPaper.BLACK -> Res.string.readingSettings__settings__papers__black
}

private fun fontName(font: ReadingFont): StringResource = when (font) {
    ReadingFont.SERIF -> Res.string.readingSettings__settings__typefaces__serif
    ReadingFont.SANS -> Res.string.readingSettings__settings__typefaces__sans
    ReadingFont.DYSLEXIA_FRIENDLY -> Res.string.readingSettings__settings__typefaces__dyslexia_friendly
    ReadingFont.ATKINSON_HYPERLEGIBLE -> Res.string.readingSettings__settings__typefaces__atkinson_hyperlegible
}

private fun spacingName(spacing: ReadingLineSpacing): StringResource = when (spacing) {
    ReadingLineSpacing.COMPACT -> Res.string.readingSettings__settings__spacings__compact
    ReadingLineSpacing.NORMAL -> Res.string.readingSettings__settings__spacings__normal
    ReadingLineSpacing.WIDE -> Res.string.readingSettings__settings__spacings__wide
}

private fun widthName(width: ReadingLineWidth): StringResource = when (width) {
    ReadingLineWidth.NARROW -> Res.string.readingSettings__settings__widths__narrow
    ReadingLineWidth.MEDIUM -> Res.string.readingSettings__settings__widths__medium
    ReadingLineWidth.WIDE -> Res.string.readingSettings__settings__widths__wide
}

private fun timeLeftName(place: TimeLeftPlace): StringResource = when (place) {
    TimeLeftPlace.Bar -> Res.string.readingSettings__settings__timeLeftBar
    TimeLeftPlace.Page -> Res.string.readingSettings__settings__timeLeftPage
}
