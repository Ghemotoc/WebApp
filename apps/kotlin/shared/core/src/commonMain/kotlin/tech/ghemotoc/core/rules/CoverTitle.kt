/*
 * The size of a title and a writer's line drawn on a cover (APPS-2d port of the fitting rules in
 * src/lib/cover-title.ts; story S1-E1-03, DoD design rules, covers).
 *
 * Every cover where we draw the title shows the full title, with no ellipsis, line clamp or
 * clipping. Titles wrap on spaces and keep their look's one size whatever their length; a title
 * shrinks only when it would run past the room its look gives it, and then just enough to fit
 * (Robert, DESIGN card, 26 Nov 2026, 21:07 UTC). A writer's name never splits inside a word
 * (Robert, 13 Dec 2026). The screen multiplies the look's size by the step these return and
 * never goes below 11 px.
 * Who calls it: the cover drawing in :shared:ui. The room per look and the letter widths are the
 * website's (index.css and board Q01); change them in cover-title.ts first, then here.
 * contracts/rule-cases/cover-title.json holds the cases the website and this file both pass.
 */
package tech.ghemotoc.core.rules

import kotlin.math.floor

/** The smallest size a drawn cover title may use, in pixels (DoD). */
const val MINIMUM_COVER_TITLE_SIZE: Int = 11

/** The three places a drawn cover sets its title. */
enum class CoverTitleLook(val value: String) {
    LABEL("label"),
    BIG_TITLE("big_title"),
    INITIAL("initial"),
}

/** The four title fonts a writer can pick. */
enum class CoverTitleFont(val value: String) {
    READING("reading"),
    DISPLAY("display"),
    SANS("sans"),
    HAND("hand"),
}

/** The room a look gives its title, in cqi (1% of the cover's width; a 2:3 cover is 150 tall). */
private class TitleRoom(val baseSize: Double, val width: Double, val height: Double, val lineHeight: Double)

/** The room a look gives the writer's line, in cqi. */
private class WriterRoom(val baseSize: Double, val width: Double)

/** How wide one letter is, in em: lower case, its roomy and wide letters, capitals, wide capitals. */
private class LetterWidths(
    val lower: Double,
    val roomy: Double,
    val wide: Double,
    val upper: Double,
    val wideUpper: Double,
)

/** Label 80.8 wide less padding; Big title 100 less 9 each side; Initial above its big letter. */
private fun roomForTitle(look: CoverTitleLook): TitleRoom = when (look) {
    CoverTitleLook.LABEL -> TitleRoom(baseSize = 12.0, width = 72.8, height = 104.0, lineHeight = 1.25)
    CoverTitleLook.BIG_TITLE -> TitleRoom(baseSize = 17.0, width = 82.0, height = 122.0, lineHeight = 1.04)
    CoverTitleLook.INITIAL -> TitleRoom(baseSize = 17.0, width = 82.0, height = 48.0, lineHeight = 1.04)
}

/** The writer's line is smaller than the title (Robert, 13 Dec 2026). */
private fun roomForWriter(look: CoverTitleLook): WriterRoom = when (look) {
    CoverTitleLook.LABEL -> WriterRoom(baseSize = 6.0, width = 72.8)
    CoverTitleLook.BIG_TITLE, CoverTitleLook.INITIAL -> WriterRoom(baseSize = 6.5, width = 82.0)
}

/** Measured in Chromium letter by letter (S1-E3-21, 24 Dec 2026), the same as the website's. */
private fun letterWidths(font: CoverTitleFont): LetterWidths = when (font) {
    CoverTitleFont.READING ->
        LetterWidths(lower = 0.56, roomy = 0.67, wide = 0.99, upper = 0.82, wideUpper = 1.1)
    CoverTitleFont.DISPLAY ->
        LetterWidths(lower = 0.57, roomy = 0.67, wide = 0.99, upper = 0.82, wideUpper = 1.1)
    CoverTitleFont.SANS ->
        LetterWidths(lower = 0.57, roomy = 0.62, wide = 0.9, upper = 0.76, wideUpper = 1.03)
    CoverTitleFont.HAND ->
        LetterWidths(lower = 0.62, roomy = 0.72, wide = 1.11, upper = 1.2, wideUpper = 1.58)
}

/** The lower-case letters a little wider than e, a and s. */
private const val ROOMY_LETTERS = "bdghknpquvüùúûñßþđ"

/** The lower-case letters about one and a half times as wide as the rest. */
private const val WIDE_LETTERS = "mwæœ"

/** The capitals wider than the rest. */
private const val WIDE_CAPITALS = "MWÆŒ"

/** A little extra width per word, for the letters just above their kind's figure. */
private const val SAFETY = 1.04

/** A pen name with spaces may wrap to two lines at most (app label rule, 12 Dec 2026). */
private const val MOST_WRITER_LINES = 2

/** The smallest step a title or name takes. */
private const val SMALLEST_FIT = 0.3

/** Splits text into its letters, keeping a letter outside the basic plane (an emoji) whole. */
private fun letters(word: String): List<String> {
    val result = mutableListOf<String>()
    var index = 0
    while (index < word.length) {
        val size = if (word[index].isHighSurrogate() && index + 1 < word.length) 2 else 1
        result.add(word.substring(index, index + size))
        index += size
    }
    return result
}

/** How wide one letter is, in em: a capital, a wide or a roomy lower-case letter or any other. */
private fun letterWidthInEm(letter: String, widths: LetterWidths): Double = when {
    letter in WIDE_CAPITALS -> widths.wideUpper
    letter != letter.lowercase() -> widths.upper
    letter in WIDE_LETTERS -> widths.wide
    letter in ROOMY_LETTERS -> widths.roomy
    else -> widths.lower
}

/** Estimates how wide a word is, in em. */
private fun wordWidthInEm(word: String, font: CoverTitleFont): Double {
    val widths = letterWidths(font)
    var total = 0.0
    // Letters differ in width, so each counts by its kind.
    for (letter in letters(word)) total += letterWidthInEm(letter, widths)
    return total * SAFETY
}

/** The words of a title, split on any run of white space (one empty word for an empty title). */
private fun words(text: String): List<String> {
    val trimmed = text.trim()
    if (trimmed.isEmpty()) return listOf("")
    val result = mutableListOf<String>()
    val current = StringBuilder()
    for (character in trimmed) {
        if (character.isWhitespace()) {
            if (current.isNotEmpty()) result.add(current.toString())
            current.clear()
        } else {
            current.append(character)
        }
    }
    if (current.isNotEmpty()) result.add(current.toString())
    return result
}

/** Counts the lines a title takes when it wraps on spaces at a given line width. */
private fun linesFor(wordWidths: List<Double>, lineWidth: Double, spaceWidth: Double): Int {
    var lines = 1
    var used = 0.0
    for (width in wordWidths) {
        // The word fits after a space on this line, or it starts the next one.
        val needed = if (used == 0.0) width else used + spaceWidth + width
        if (needed <= lineWidth || used == 0.0) {
            used = needed
        } else {
            lines += 1
            used = width
        }
    }
    return lines
}

/** Rounds to two decimals the way JavaScript's Math.round does (halves go up). */
private fun roundToHundredths(value: Double): Double = floor(value * 100 + 0.5) / 100

/**
 * The step a title's size takes so the whole title fits its cover: from 1, down 0.02 at a time,
 * only until the longest word fits one line and every line fits the room the look gives it.
 *
 * @return the multiplier, between 0.3 and 1.
 */
fun coverTitleFit(title: String, look: CoverTitleLook, font: CoverTitleFont): Double {
    val room = roomForTitle(look)
    val wordWidths = words(title).map { word -> wordWidthInEm(word, font) }
    val spaceWidth = letterWidths(font).lower * 0.5
    val longestWord = wordWidths.max()
    var fit = 1.0
    while (fit > SMALLEST_FIT) {
        val size = room.baseSize * fit
        val lineWidth = room.width / size
        val height = linesFor(wordWidths, lineWidth, spaceWidth) * room.lineHeight * size
        if (longestWord <= lineWidth && height <= room.height) return roundToHundredths(fit)
        fit -= 0.02
    }
    return SMALLEST_FIT
}

/**
 * The step the writer's name takes so it always fits and never splits inside a word: from 1,
 * down 0.02 at a time, until the longest word fits one line and the name fits two lines.
 *
 * @param name the pen name, @username or a classic's author.
 * @return the multiplier, between 0.3 and 1.
 */
fun coverWriterFit(name: String, look: CoverTitleLook): Double {
    val room = roomForWriter(look)
    // The writer line is Inter 400; the sans widths (measured at 700) err on the small side.
    val wordWidths = words(name).map { word -> wordWidthInEm(word, CoverTitleFont.SANS) }
    val spaceWidth = letterWidths(CoverTitleFont.SANS).lower * 0.5
    val longestWord = wordWidths.max()
    var fit = 1.0
    while (fit > SMALLEST_FIT) {
        val lineWidth = room.width / (room.baseSize * fit)
        val lines = linesFor(wordWidths, lineWidth, spaceWidth)
        if (longestWord <= lineWidth && lines <= MOST_WRITER_LINES) return roundToHundredths(fit)
        fit -= 0.02
    }
    return SMALLEST_FIT
}
