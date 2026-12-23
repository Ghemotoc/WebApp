/*
 * How a chapter's text looks for a set of reading settings (APPS-RS-1 port of
 * src/features/reading/lib/readingStyle.ts and nightByClock.ts; stories S1-E4-02 and IDEAS-1).
 * Who calls it: chapterPaper() in :shared:data, and ReadingTextStyle.kt in :shared:ui.
 * What it calls next: nothing; plain sums.
 * contracts/rule-cases/reading-look.json holds the cases the website and this file both pass.
 *
 * Times of day are minutes since midnight on the device's own clock, so nothing here reads a
 * clock and every rule can be tested.
 */
package tech.ghemotoc.core.rules

import tech.ghemotoc.core.database.ReadingLineSpacing
import tech.ghemotoc.core.database.ReadingLineWidth
import kotlin.math.floor

/** The smallest text size the slider offers. */
const val SMALLEST_TEXT_SIZE = 14

/** The largest text size the slider offers. */
const val LARGEST_TEXT_SIZE = 28

/** The size a chapter starts at from 600 wide, and on a phone (CALM-5). */
private const val WIDE_START_SIZE = 20
private const val PHONE_START_SIZE = 17
private const val PHONE_WIDTH = 600.0

/** The device's normal text size, which the start sizes are drawn for. */
private const val NORMAL_ROOT_SIZE = 16.0

private const val LAST_HOUR = 23
private const val LAST_MINUTE = 59
private const val MINUTES_IN_AN_HOUR = 60

/** "HH:MM", with anything after it (the database writes "22:30:00"). */
private val timePattern = Regex("^([0-9]{2}):([0-9]{2})")

/** Minutes since midnight for [time] ("HH:MM"), or null when it isn't a time. */
fun minutesOf(time: String): Int? {
    val match = timePattern.find(time) ?: return null
    val (hours, minutes) = match.destructured
    if (hours.toInt() > LAST_HOUR || minutes.toInt() > LAST_MINUTE) return null
    return hours.toInt() * MINUTES_IN_AN_HOUR + minutes.toInt()
}

/**
 * Whether [nowMinutes] falls inside the reader's night hours, [nightFrom] to [nightUntil]
 * ("HH:MM"). A span whose end is earlier than its start runs past midnight. False when a time is
 * missing or both are the same.
 */
fun isInsideNightHours(nowMinutes: Int, nightFrom: String?, nightUntil: String?): Boolean {
    val start = nightFrom?.let(::minutesOf)
    val end = nightUntil?.let(::minutesOf)
    if (start == null || end == null || start == end) return false
    return if (start < end) nowMinutes in start until end else nowMinutes >= start || nowMinutes < end
}

/** Keeps [size] inside the slider's range, rounded to a whole number. */
fun clampTextSize(size: Double): Int {
    // Half rounds up, as JavaScript's Math.round does; kotlin.math.round would go to the even number.
    val rounded = floor(size + 0.5)
    return rounded.coerceIn(SMALLEST_TEXT_SIZE.toDouble(), LARGEST_TEXT_SIZE.toDouble()).toInt()
}

/**
 * The text size that follows the device's own setting, for a reader who picked none.
 * @param rootFontSize 16 times the device's font scale.
 * @param windowWidth the window's width; under 600 the text starts smaller.
 */
fun deviceTextSize(rootFontSize: Double, windowWidth: Double): Int {
    val startSize = if (windowWidth < PHONE_WIDTH) PHONE_START_SIZE else WIDE_START_SIZE
    if (!rootFontSize.isFinite() || rootFontSize <= 0) return startSize
    return clampTextSize(startSize * rootFontSize / NORMAL_ROOT_SIZE)
}

/** The line height, as a share of the text size. */
fun readingLineHeight(spacing: ReadingLineSpacing): Double =
    when (spacing) {
        ReadingLineSpacing.COMPACT -> 1.5
        ReadingLineSpacing.NORMAL -> 1.7
        ReadingLineSpacing.WIDE -> 2.0
    }

/** The widest the text column grows, in px on the website and dp in the apps. */
fun readingColumnWidth(width: ReadingLineWidth): Int =
    when (width) {
        ReadingLineWidth.NARROW -> 560
        ReadingLineWidth.MEDIUM -> 680
        ReadingLineWidth.WIDE -> 780
    }
