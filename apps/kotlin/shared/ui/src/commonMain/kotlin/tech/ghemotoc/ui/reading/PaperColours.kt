/*
 * The page and text colours of each paper (APPS-ME-1; the website's .tmc-reading-page--… classes).
 * Who calls it: Settings › How chapters look, and the reader.
 * What it calls next: the generated tokens.
 */
package tech.ghemotoc.ui.reading

import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import tech.ghemotoc.core.database.ReadingPaper
import tech.ghemotoc.ui.theme.GhemotocNightColors
import tech.ghemotoc.ui.theme.GhemotocTokens

/** A page and the words on it. */
data class PaperColours(val page: Color, val words: Color)

/**
 * The colours of [paper]. At night the tokens make each paper dark, as on the website; Black is
 * the night paper by day too.
 */
@Composable
fun paperColours(paper: ReadingPaper): PaperColours {
    val colors = GhemotocTokens.colors
    return when (paper) {
        ReadingPaper.WHITE -> PaperColours(colors.readingPaperWhite, colors.storyInk)
        ReadingPaper.SEPIA -> PaperColours(colors.storyPaper, colors.storyInk)
        ReadingPaper.GREY -> PaperColours(colors.readingPaperGrey, colors.storyInk)
        ReadingPaper.BLACK -> PaperColours(GhemotocNightColors.storyPaper, GhemotocNightColors.storyInk)
    }
}
