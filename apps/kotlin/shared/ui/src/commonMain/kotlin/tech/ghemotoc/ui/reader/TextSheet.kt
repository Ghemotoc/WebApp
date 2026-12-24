/*
 * The window that sets the text's size, the page and the font, and the window a footnote opens in
 * (APPS-HUB-3; in this look since S1-E16-18f; boards B04, B04b and B16).
 * Who calls it: ReaderScreen.
 * What it calls next: the shared reading settings, so the page behind the window changes at once.
 * The line spacing, the width and the rest are in Settings › How chapters look.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.ReadingPaper
import tech.ghemotoc.data.ReadingSettings
import tech.ghemotoc.data.ReadingSettingsChange
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.TabsRow
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.reading.SizeSlider
import tech.ghemotoc.ui.reading.fontName
import tech.ghemotoc.ui.reading.fontsInOrder
import tech.ghemotoc.ui.reading.paperName
import tech.ghemotoc.ui.reading.readingTextSize
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appReader__font
import tech.ghemotoc.ui.resources.appReader__text
import tech.ghemotoc.ui.resources.readingSettings__settings__saveFailed
import tech.ghemotoc.ui.resources.reading__footnote__heading
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.theme.phoneTextScale

/** What the window can do. */
internal class TextSheetActions(
    val pickPaper: (ReadingPaper) -> Unit,
    val change: (ReadingSettingsChange) -> Unit,
    val close: () -> Unit,
)

/**
 * Text size, paper and font. Every change shows on the page at once and saves itself.
 *
 * @param settings what the page shows now.
 * @param couldNotSave the last change is on the page but not kept yet.
 */
@Composable
internal fun TextSheet(settings: ReadingSettings, couldNotSave: Boolean, actions: TextSheetActions) {
    val size = readingTextSize(settings, phoneTextScale(), windowSize())
    // The page is hardly darkened, because the reader looks at it while choosing.
    WindowPage(stringResource(Res.string.appReader__text), actions.close, darkensPage = false) {
        if (couldNotSave) ProblemLine(stringResource(Res.string.readingSettings__settings__saveFailed))
        SizeSlider(size, spokenSize = size.toString()) { picked -> actions.change { it.copy(textSize = picked) } }
        val papers = ReadingPaper.entries
        TabsRow(
            papers.map { stringResource(paperName(it)) },
            picked = papers.indexOf(settings.paper),
            onPick = { actions.pickPaper(papers[it]) },
        )
        val fonts = fontsInOrder.map { PickChoice(it, stringResource(fontName(it))) }
        LastRow {
            PickRow(stringResource(Res.string.appReader__font), fonts, settings.font) { font ->
                actions.change { it.copy(font = font) }
            }
        }
    }
}

/** A note from the writer, or from the classic's editor. */
@Composable
internal fun FootnoteSheet(footnote: TextRun.Footnote, look: TextLook, onClose: () -> Unit) {
    WindowPage(stringResource(Res.string.reading__footnote__heading, footnote.number), onClose) {
        val runs = remember(footnote) { inlineRuns(footnote.note, FootnoteCounter()) }
        RunsText(runs, look, style = look.body.copy(color = GhemotocTokens.colors.body))
    }
}
