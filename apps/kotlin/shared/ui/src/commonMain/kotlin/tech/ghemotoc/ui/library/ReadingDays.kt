/*
 * The rules of the reading-days chart: how tall a bar is and which weekday a date is
 * (APPS-LIB-1; the website's ReadingHabitChart).
 * Who calls it: ReadingDaysBox.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.library

/** Days in a week. */
private const val DAYS_IN_A_WEEK = 7

/** Sakamoto's month offsets: how far each month's first day is from January's, March first. */
private val monthOffsets = listOf(0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4)

/**
 * The weekday of a date.
 *
 * @param date as the database writes it, "2026-12-23".
 * @return 0 for Monday to 6 for Sunday, or null for a text that isn't a date.
 */
fun weekdayOf(date: String): Int? {
    val parts = date.split("-").map { it.toIntOrNull() ?: return null }
    if (parts.size != 3 || parts[1] !in 1..12) return null
    val (year, month, day) = parts
    // January and February count as the end of the year before, so a leap day falls last.
    val shifted = if (month < 3) year - 1 else year
    val fromSunday =
        (shifted + shifted / 4 - shifted / 100 + shifted / 400 + monthOffsets[month - 1] + day) % DAYS_IN_A_WEEK
    return (fromSunday + DAYS_IN_A_WEEK - 1) % DAYS_IN_A_WEEK
}

/** The minutes at the top of the chart: the best day or the target, whichever is more. */
fun chartTop(habit: ReadingHabitAnswer): Int =
    maxOf(habit.lastSevenDays.maxOfOrNull { it.minutes } ?: 0, habit.target ?: 0, 1)

/** How much of the chart's height [minutes] takes, from 0 to 1. */
fun shareOfChart(minutes: Int, top: Int): Float = (minutes.toFloat() / top).coerceIn(0f, 1f)
