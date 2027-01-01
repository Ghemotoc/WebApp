/*
 * The reader's own paper behind a text: its colour by day, at night and by the clock, and the
 * settings that go with it (APPS-HUB-3; its own file since S1-E16-27).
 * Who calls it: ReaderScreen for a chapter and GuideScreen for a writing guide.
 * What it calls next: the shared reading settings of the account, and ClockStrip for the color
 * behind the clock.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.background
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import kotlin.time.Duration.Companion.seconds
import kotlinx.coroutines.delay
import tech.ghemotoc.core.database.ReadingPaper
import tech.ghemotoc.data.ReadingSettings
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.chapterPaper
import tech.ghemotoc.data.minutesIntoTheDay
import tech.ghemotoc.ui.components.StatusBarStrip
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.TakesClockStrip
import tech.ghemotoc.ui.reading.paperColours
import tech.ghemotoc.ui.theme.GhemotocTheme

/** How long a text waits for the saved settings before it opens with the usual ones. */
private val LongestSettingsWait = 1.seconds

/**
 * How the open text looks.
 *
 * @property settings the reader's settings, with the paper this text shows.
 * @property pageColour the page behind the words and the bars.
 * @property couldNotSave the last change is on the page but not kept yet.
 * @property pickPaper shows another paper on this text.
 */
internal class PaperLook(
    val settings: ReadingSettings,
    val pageColour: Color,
    val couldNotSave: Boolean,
    val pickPaper: (ReadingPaper) -> Unit,
)

/**
 * The page.
 *
 * @param content what is on it, drawn in the night colours on black paper.
 */
@Composable
internal fun ReadingPaperPage(modifier: Modifier, content: @Composable BoxScope.(PaperLook) -> Unit) {
    val reading by LocalGhemotocBackend.current.readingSettings.state.collectAsStateWithLifecycle()
    // Night by the clock is decided once, so the page never changes color under the reader's eyes.
    val openedAt = rememberSaveable { minutesIntoTheDay() }
    var pickedPaper by rememberSaveable { mutableStateOf<String?>(null) }
    val paper = chapterPaper(reading.settings, openedAt, ReadingPaper.entries.firstOrNull { it.name == pickedPaper })
    val isPhoneDark = isSystemInDarkTheme()
    Column(modifier.fillMaxSize()) {
        GhemotocTheme(night = isPhoneDark || paper == ReadingPaper.BLACK) {
            val pageColour = paperColours(paper).page
            // The paper goes up behind the clock too, and the clock turns dark or light with it (board B05).
            TakesClockStrip(pageColour)
            StatusBarStrip(pageColour)
            val look = PaperLook(reading.settings.copy(paper = paper), pageColour, reading.couldNotSave) { pickedPaper = it.name }
            Box(Modifier.fillMaxSize().background(pageColour)) { content(look) }
        }
    }
}

/** Holds the first drawing for the settings, so the text doesn't change size as it opens; never for long. */
@Composable
internal fun <T> onceSettled(state: ScreenState<T>): ScreenState<T> {
    val reading by LocalGhemotocBackend.current.readingSettings.state.collectAsStateWithLifecycle()
    var isWaitOver by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) {
        delay(LongestSettingsWait)
        isWaitOver = true
    }
    val isSettled = reading.isLoaded || reading.couldNotLoad || isWaitOver
    return if (isSettled || state !is ScreenState.Ready) state else ScreenState.Loading
}

/** What the text window does: a change goes to the shared settings, a paper also to this text. */
@Composable
internal fun textSheetActions(look: PaperLook, close: () -> Unit): TextSheetActions {
    val keeper = LocalGhemotocBackend.current.readingSettings
    return TextSheetActions(
        pickPaper = { paper ->
            // Picked by hand it wins over night by the clock until the next text.
            look.pickPaper(paper)
            keeper.change { it.copy(paper = paper) }
        },
        change = keeper::change,
        close = close,
    )
}
