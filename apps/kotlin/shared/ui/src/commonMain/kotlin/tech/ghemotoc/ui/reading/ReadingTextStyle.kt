/*
 * Turns the reading settings into the look of chapter text (APPS-RS-1; story S1-E4-02; the
 * website's src/features/reading/lib/readingStyle.ts).
 * Who calls it: the reader, for every block of a chapter, and the sample in Settings › Reading.
 * What it calls next: the shared rules in tech.ghemotoc.core.rules (ReadingLook.kt) and the
 * bundled fonts (GhemotocTokens.fonts).
 */
package tech.ghemotoc.ui.reading

import androidx.compose.runtime.Composable
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.em
import tech.ghemotoc.core.database.ReadingFont
import tech.ghemotoc.core.rules.deviceTextSize
import tech.ghemotoc.core.rules.readingColumnWidth
import tech.ghemotoc.core.rules.readingLineHeight
import tech.ghemotoc.data.ReadingSettings
import tech.ghemotoc.ui.theme.GhemotocFonts
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The device's normal text size, which its font scale multiplies. */
private const val NORMAL_ROOT_SIZE = 16.0

/** OpenDyslexic's letters stand a little further apart, as on the website. */
private val dyslexiaLetterSpacing = 0.04.em

/**
 * The style for chapter text; the page's colour is the paper's, so none is set here.
 *
 * A size the reader picked is that size whatever the device's own text setting is, because the
 * reader chose it by eye. With none picked the text follows the device, up to the slider's largest.
 * @param windowWidth the window's width; under 600 dp the text starts smaller.
 */
@Composable
fun readingTextStyle(settings: ReadingSettings, windowWidth: Dp): TextStyle {
    val density = LocalDensity.current
    val size = readingTextSize(settings, density.fontScale, windowWidth)
    // Dp to sp undoes the device's font scale, which readingTextSize has counted already.
    val fontSize = with(density) { size.dp.toSp() }
    return TextStyle(
        fontFamily = readingFontFamily(settings.font, GhemotocTokens.fonts),
        fontWeight = FontWeight.Normal,
        fontSize = fontSize,
        lineHeight = fontSize * readingLineHeight(settings.lineSpacing),
        letterSpacing = if (settings.font == ReadingFont.DYSLEXIA_FRIENDLY) dyslexiaLetterSpacing else 0.em,
    )
}

/** The size the text shows at, in dp: the picked one, or the device's. The slider's label reads it too. */
fun readingTextSize(settings: ReadingSettings, fontScale: Float, windowWidth: Dp): Int =
    settings.textSize ?: deviceTextSize(NORMAL_ROOT_SIZE * fontScale, windowWidth.value.toDouble())

/** The widest the chapter's column grows. */
fun readingColumn(settings: ReadingSettings): Dp = readingColumnWidth(settings.lineWidth).dp

/** The bundled family behind each choice. */
fun readingFontFamily(font: ReadingFont, fonts: GhemotocFonts): FontFamily =
    when (font) {
        ReadingFont.SANS -> fonts.body
        ReadingFont.SERIF -> fonts.story
        ReadingFont.DYSLEXIA_FRIENDLY -> fonts.dyslexia
        ReadingFont.ATKINSON_HYPERLEGIBLE -> fonts.hyperlegible
    }
