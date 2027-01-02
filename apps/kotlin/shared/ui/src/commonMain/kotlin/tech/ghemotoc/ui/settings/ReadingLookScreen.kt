/*
 * Settings › Reading: how chapters look (APPS-ME-1; as rows since S1-E16-22; board J34, story
 * S1-E4-02 on the website).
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
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.DpSize
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.ReadingLineSpacing
import tech.ghemotoc.core.database.ReadingLineWidth
import tech.ghemotoc.core.database.ReadingPaper
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ReadingSettings
import tech.ghemotoc.data.ReadingSettingsChange
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.TimeLeftPlace
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.components.TabsRow
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.reading.SizeSlider
import tech.ghemotoc.ui.reading.fontName
import tech.ghemotoc.ui.reading.fontsInOrder
import tech.ghemotoc.ui.reading.paperColours
import tech.ghemotoc.ui.reading.paperName
import tech.ghemotoc.ui.reading.readingTextSize
import tech.ghemotoc.ui.reading.readingTextStyle
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appProfile__stories
import tech.ghemotoc.ui.resources.appReader__font
import tech.ghemotoc.ui.resources.appSettings__reading
import tech.ghemotoc.ui.resources.library__habit__heading
import tech.ghemotoc.ui.resources.readingSettings__settings__followDevice
import tech.ghemotoc.ui.resources.readingSettings__settings__lineSpacing
import tech.ghemotoc.ui.resources.readingSettings__settings__lineWidth
import tech.ghemotoc.ui.resources.readingSettings__settings__saveFailed
import tech.ghemotoc.ui.resources.readingSettings__settings__spacings__compact
import tech.ghemotoc.ui.resources.readingSettings__settings__spacings__normal
import tech.ghemotoc.ui.resources.readingSettings__settings__spacings__wide
import tech.ghemotoc.ui.resources.readingSettings__settings__textSizeFromDevice
import tech.ghemotoc.ui.resources.readingSettings__settings__textSizeValue
import tech.ghemotoc.ui.resources.readingSettings__settings__timeLeft
import tech.ghemotoc.ui.resources.readingSettings__settings__timeLeftBar
import tech.ghemotoc.ui.resources.readingSettings__settings__timeLeftPage
import tech.ghemotoc.ui.resources.readingSettings__settings__widths__medium
import tech.ghemotoc.ui.resources.readingSettings__settings__widths__narrow
import tech.ghemotoc.ui.resources.readingSettings__settings__widths__wide
import tech.ghemotoc.ui.resources.settingsReading__chapters__previewText
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.theme.phoneTextScale

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun ReadingLookScreen(modifier: Modifier) {
    val keeper = LocalGhemotocBackend.current.readingSettings
    val state by keeper.state.collectAsStateWithLifecycle()
    val title = stringResource(Res.string.appSettings__reading)
    SettingsFrame(title, modifier) {
        when {
            state.isLoaded -> {
                if (state.couldNotSave) ProblemLine(stringResource(Res.string.readingSettings__settings__saveFailed))
                LookControls(state.settings, keeper::change)
                ReadingDaysRow()
            }
            state.couldNotLoad -> CouldNotLoad(DataProblem.Unknown, failedTries = 0, onTryAgain = keeper::tryAgain)
            else -> LoadingPlaceholder(title) { SettingsSkeleton() }
        }
    }
}

/** The way to reading days and the reading goal, which only a member has (S1-E16-109). */
@Composable
private fun ReadingDaysRow() {
    val signIn by LocalGhemotocBackend.current.session.signInState.collectAsStateWithLifecycle(SignInState.Checking)
    val navigator = LocalAppNavigator.current
    if (signIn != SignInState.SignedIn) return
    SettingsGroup {
        row { SettingRow(stringResource(Res.string.library__habit__heading), onOpen = { navigator.open(AppRoute.ReadingDays) }) }
    }
}

/** The preview, then every choice. */
@Composable
private fun LookControls(settings: ReadingSettings, onChange: (ReadingSettingsChange) -> Unit) {
    // The preview and the slider both need the window's width: small windows start with smaller text.
    val window = windowSize()
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
        SectionTitle(stringResource(Res.string.appProfile__stories))
        Preview(settings, window)
        TextSizeSlider(settings, window, onChange)
        PaperTabs(settings, onChange)
        TextRows(settings, window, onChange)
    }
}

/** Two lines of a chapter in the chosen look. */
@Composable
private fun Preview(settings: ReadingSettings, window: DpSize) {
    val paper = paperColours(settings.paper)
    val shape = RoundedCornerShape(GhemotocRadii.card)
    Text(
        stringResource(Res.string.settingsReading__chapters__previewText),
        Modifier
            .fillMaxWidth()
            .background(paper.page, shape)
            .border(GhemotocFixed.line, GhemotocTokens.colors.border, shape)
            .padding(GhemotocSpace.cardInside),
        style = readingTextStyle(settings, window),
        color = paper.words,
    )
}

/** The size of the text; moving it stops following the phone. */
@Composable
private fun TextSizeSlider(settings: ReadingSettings, window: DpSize, onChange: (ReadingSettingsChange) -> Unit) {
    val size = readingTextSize(settings, phoneTextScale(), window)
    val spoken = if (settings.textSize == null) {
        Res.string.readingSettings__settings__textSizeFromDevice
    } else {
        Res.string.readingSettings__settings__textSizeValue
    }
    SizeSlider(size, stringResource(spoken, size)) { picked -> onChange { it.copy(textSize = picked) } }
}

/** The color of the page. */
@Composable
private fun PaperTabs(settings: ReadingSettings, onChange: (ReadingSettingsChange) -> Unit) {
    val papers = ReadingPaper.entries
    TabsRow(
        papers.map { stringResource(paperName(it)) },
        picked = papers.indexOf(settings.paper),
        onPick = { place -> onChange { it.copy(paper = papers[place]) } },
    )
}

/** The rest, a row each. */
@Composable
private fun TextRows(settings: ReadingSettings, window: DpSize, onChange: (ReadingSettingsChange) -> Unit) {
    val size = readingTextSize(settings, phoneTextScale(), window)
    val fonts = fontsInOrder.map { PickChoice(it, stringResource(fontName(it))) }
    val spacings = ReadingLineSpacing.entries.map { PickChoice(it, stringResource(spacingName(it))) }
    val widths = ReadingLineWidth.entries.map { PickChoice(it, stringResource(widthName(it))) }
    val places = TimeLeftPlace.entries.map { PickChoice(it, stringResource(timeLeftName(it))) }
    SettingsGroup {
        row {
            SwitchRow(
                stringResource(Res.string.readingSettings__settings__followDevice),
                hint = null,
                isOn = settings.textSize == null,
                // Turned off, the text keeps the size it has now, so nothing jumps.
                onChange = { follows -> onChange { it.copy(textSize = if (follows) null else size) } },
            )
        }
        row {
            PickRow(stringResource(Res.string.appReader__font), fonts, settings.font) { font -> onChange { it.copy(font = font) } }
        }
        row {
            PickRow(stringResource(Res.string.readingSettings__settings__lineSpacing), spacings, settings.lineSpacing) { spacing ->
                onChange { it.copy(lineSpacing = spacing) }
            }
        }
        row {
            PickRow(stringResource(Res.string.readingSettings__settings__lineWidth), widths, settings.lineWidth) { width ->
                onChange { it.copy(lineWidth = width) }
            }
        }
        row {
            PickRow(stringResource(Res.string.readingSettings__settings__timeLeft), places, settings.timeLeft) { place ->
                onChange { it.copy(timeLeft = place) }
            }
        }
    }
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
