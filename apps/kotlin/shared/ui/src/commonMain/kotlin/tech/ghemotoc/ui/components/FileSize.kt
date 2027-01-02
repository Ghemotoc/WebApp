/*
 * A file's size in words, "840 kB" or "2.4 MB" (S1-E16-100; the website's fileSize.ts, S1-E13-02).
 * Who calls it: Settings › Data requests. FileSizeTest covers it.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.components

import kotlin.math.roundToLong

/** One kilobyte and one megabyte in bytes, the decimal units every phone shows. */
private const val KILOBYTE = 1_000.0
private const val MEGABYTE = 1_000_000L

/** A tenth of a megabyte in bytes. */
private const val TENTH = 100_000.0

/** Keeps the number and its unit on one line. */
private const val FIXED_SPACE = '\u00A0'

/**
 * Writes a size the way the website does.
 *
 * @param language the interface language: English writes 2.4, every other one 2,4, and French
 *   counts in "octets".
 */
fun fileSizeText(bytes: Long, language: String): String {
    val unit = if (language == "fr") "o" else "B"
    // Under a megabyte, whole kilobytes, at least one.
    if (bytes < MEGABYTE) {
        val kilobytes = (bytes / KILOBYTE).roundToLong().coerceAtLeast(1)
        return "$kilobytes${FIXED_SPACE}k$unit"
    }
    // From a megabyte, one decimal, and none when it is a zero.
    val tenths = (bytes / TENTH).roundToLong()
    val comma = if (language == "en") "." else ","
    val decimal = if (tenths % 10 == 0L) "" else "$comma${tenths % 10}"
    return "${tenths / 10}$decimal${FIXED_SPACE}M$unit"
}
