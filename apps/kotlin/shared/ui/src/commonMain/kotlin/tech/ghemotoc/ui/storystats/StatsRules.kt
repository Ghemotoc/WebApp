/*
 * Small rules of Story stats that need no screen (S1-E16-38; the website's hoursGrid.ts and
 * StatsChapterRows.tsx).
 * Who calls it: StatsSections and ReadThroughBars. Tested in StatsRulesTest.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.storystats

import tech.ghemotoc.core.api.StoryStats

/** How many chapters a long book opens on. */
private const val CHAPTERS_AT_FIRST = 5

/** The hour that brings the most reads, the first one of several; null while every hour has fewer than 5. */
fun busiestHour(hours: List<StoryStats.HoursItem>): StoryStats.HoursItem? =
    hours.filter { (it.reads ?: 0) > 0 }.maxByOrNull { it.reads ?: 0 }

/** How many of [chapters] chapters stay folded away at first: a long book opens on its last five. */
fun chaptersFoldedAway(chapters: Int): Int = maxOf(0, chapters - CHAPTERS_AT_FIRST)

/** A rate with one decimal at most: "9.4", and "9" for a whole one. */
fun rateText(rate: Double): String {
    val tenths = kotlin.math.round(rate * 10).toLong()
    return if (tenths % 10 == 0L) "${tenths / 10}" else "${tenths / 10}.${tenths % 10}"
}
