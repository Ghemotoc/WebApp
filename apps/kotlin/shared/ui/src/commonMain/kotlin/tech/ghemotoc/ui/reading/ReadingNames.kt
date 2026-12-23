/*
 * The names of the papers and the story fonts, in the website's order (APPS-ME-1; story S1-E4-02).
 * Who calls it: Settings › How chapters look, and the reader's text sheet.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.reading

import org.jetbrains.compose.resources.StringResource
import tech.ghemotoc.core.database.ReadingFont
import tech.ghemotoc.core.database.ReadingPaper
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.readingSettings__settings__papers__black
import tech.ghemotoc.ui.resources.readingSettings__settings__papers__grey
import tech.ghemotoc.ui.resources.readingSettings__settings__papers__sepia
import tech.ghemotoc.ui.resources.readingSettings__settings__papers__white
import tech.ghemotoc.ui.resources.readingSettings__settings__typefaces__atkinson_hyperlegible
import tech.ghemotoc.ui.resources.readingSettings__settings__typefaces__dyslexia_friendly
import tech.ghemotoc.ui.resources.readingSettings__settings__typefaces__sans
import tech.ghemotoc.ui.resources.readingSettings__settings__typefaces__serif

/** The website's order: the usual story font first. */
internal val fontsInOrder = listOf(
    ReadingFont.SERIF,
    ReadingFont.SANS,
    ReadingFont.DYSLEXIA_FRIENDLY,
    ReadingFont.ATKINSON_HYPERLEGIBLE,
)

/** The word for [paper]. */
internal fun paperName(paper: ReadingPaper): StringResource = when (paper) {
    ReadingPaper.WHITE -> Res.string.readingSettings__settings__papers__white
    ReadingPaper.SEPIA -> Res.string.readingSettings__settings__papers__sepia
    ReadingPaper.GREY -> Res.string.readingSettings__settings__papers__grey
    ReadingPaper.BLACK -> Res.string.readingSettings__settings__papers__black
}

/** The name of [font]; proper names, the same in every language. */
internal fun fontName(font: ReadingFont): StringResource = when (font) {
    ReadingFont.SERIF -> Res.string.readingSettings__settings__typefaces__serif
    ReadingFont.SANS -> Res.string.readingSettings__settings__typefaces__sans
    ReadingFont.DYSLEXIA_FRIENDLY -> Res.string.readingSettings__settings__typefaces__dyslexia_friendly
    ReadingFont.ATKINSON_HYPERLEGIBLE -> Res.string.readingSettings__settings__typefaces__atkinson_hyperlegible
}
