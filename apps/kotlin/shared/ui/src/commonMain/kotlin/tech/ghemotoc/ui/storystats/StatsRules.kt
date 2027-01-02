/*
 * Small rules of Story stats that need no screen (S1-E16-38; the website's hoursGrid.ts and
 * StatsChapterRows.tsx), and the height of the line of followers (S1-E16-108; followersLineGeometry.ts).
 * Who calls it: StatsSections, ReadThroughBars and FollowersGroup. Tested in StatsRulesTest.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.storystats

import kotlin.math.floor
import kotlin.math.log10
import kotlin.math.pow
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

/** Where "fewer than 5" is drawn, so that its real size never shows. */
private const val FEWER_THAN_FIVE_HEIGHT = 2.5

/** The chart is never lower than this, or a first follower would fill its whole height. */
private const val LOWEST_TOP = 6.0

/** The three equal steps of the chart's height, and the round numbers a step may be. */
private const val STEPS = 3
private val roundSteps = listOf(1, 2, 5, 10)

/**
 * How high each total stands on the chart, from 0 at its foot to 1 at its top.
 *
 * The top is three times a round step (1, 2 or 5 and their tens), as on the website, so the same
 * followers draw the same line in both.
 *
 * @param totals the followers of each point, null for "fewer than 5".
 */
fun followerHeights(totals: List<Int?>): List<Double> {
    val values = totals.map { it?.toDouble() ?: FEWER_THAN_FIVE_HEIGHT }
    val rough = maxOf(LOWEST_TOP, values.maxOrNull() ?: 0.0) / STEPS
    val power = 10.0.pow(floor(log10(rough)))
    val step = (roundSteps.firstOrNull { it * power >= rough } ?: roundSteps.last()) * power
    return values.map { it / (step * STEPS) }
}
