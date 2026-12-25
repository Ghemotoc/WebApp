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
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.em
import kotlin.math.roundToInt
import tech.ghemotoc.core.database.ReadingFont
import tech.ghemotoc.core.rules.SMALLEST_TEXT_SIZE
import tech.ghemotoc.core.rules.deviceTextSize
import tech.ghemotoc.core.rules.readingColumnWidth
import tech.ghemotoc.core.rules.readingLineHeight
import tech.ghemotoc.data.ReadingSettings
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocFonts
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.theme.WindowWidth
import tech.ghemotoc.ui.theme.phoneTextScale
import tech.ghemotoc.ui.theme.windowWidthOf

/** The device's normal text size, which its font scale multiplies. */
private const val NORMAL_ROOT_SIZE = 16.0

/** OpenDyslexic's letters stand a little further apart, as on the website. */
private val dyslexiaLetterSpacing = 0.04.em

/**
 * The style for chapter text; the page's colour is the paper's, so none is set here.
 *
 * A size the reader picked is that size whatever the device's own text setting is, because the
 * reader chose it by eye. With none picked the text follows the device, with no limit on a phone
 * (Sasha's rules, "Largest text", 23 Dec 2026).
 * @param window the window's size; on a phone the text starts smaller.
 */
@Composable
fun readingTextStyle(settings: ReadingSettings, window: DpSize): TextStyle {
    val density = LocalDensity.current
    val size = readingTextSize(settings, phoneTextScale(), window)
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

/**
 * The style for a recipe's and a guide's words (S1-E16-26): ingredients and steps are read at a
 * glance, so they use the interface's font. It grows and shrinks with the reader's own size, and an
 * easy-to-read font the reader picked stays.
 *
 * @param story the style of the same reader's chapter text.
 */
@Composable
fun plainTextStyle(story: TextStyle, settings: ReadingSettings, window: DpSize): TextStyle {
    val usual = GhemotocText.body
    val share = usual.fontSize.value / GhemotocFixed.readerTextOnPhone.value
    val size = (readingTextSize(settings, phoneTextScale(), window) * share).coerceAtLeast(GhemotocText.meta.fontSize.value)
    val fontSize = with(LocalDensity.current) { size.dp.toSp() }
    return story.copy(
        fontFamily = if (settings.font == ReadingFont.SERIF) GhemotocTokens.fonts.body else story.fontFamily,
        fontSize = fontSize,
        lineHeight = fontSize * (usual.lineHeight.value / usual.fontSize.value),
    )
}

/**
 * The size the text shows at, in dp: the picked one, or one that follows the device. The slider's
 * label reads it too.
 *
 * On a phone it starts at 18 (the approved app drawings, 23 Dec 2026), where the website starts at
 * 17. A tablet keeps the website's start until its own frame is built (S1-E16-18g).
 */
fun readingTextSize(settings: ReadingSettings, fontScale: Float, window: DpSize): Int {
    val picked = settings.textSize
    return when {
        picked != null -> picked
        windowWidthOf(window) == WindowWidth.PHONE -> phoneTextSize(fontScale)
        else -> deviceTextSize(NORMAL_ROOT_SIZE * fontScale, window.width.value.toDouble())
    }
}

/** The phone's start size times its text setting: past the slider's largest too, never under its smallest. */
private fun phoneTextSize(fontScale: Float): Int =
    (GhemotocFixed.readerTextOnPhone.value * fontScale).roundToInt().coerceAtLeast(SMALLEST_TEXT_SIZE)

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
