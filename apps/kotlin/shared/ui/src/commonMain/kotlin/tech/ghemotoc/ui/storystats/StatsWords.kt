/*
 * The words and numbers of Story stats as the page and its file write them (S1-E16-38).
 * Who calls it: StoryStatsScreen, StatsSections and ReadThroughBars.
 * What it calls next: the website's own texts of the page, and the phone's names of countries and
 * languages.
 */
package tech.ghemotoc.ui.storystats

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import kotlin.math.abs
import kotlin.math.roundToInt
import org.jetbrains.compose.resources.PluralStringResource
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.rules.decimalText
import tech.ghemotoc.core.rules.groupedNumber
import tech.ghemotoc.data.StatsPeriod
import tech.ghemotoc.ui.platform.countryName
import tech.ghemotoc.ui.platform.languageName
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStats__percent
import tech.ghemotoc.ui.resources.storyStats__chapters__chapterNumber
import tech.ghemotoc.ui.resources.storyStats__countries__other
import tech.ghemotoc.ui.resources.storyStats__fewerThanFive
import tech.ghemotoc.ui.resources.storyStats__filters__periods__12m
import tech.ghemotoc.ui.resources.storyStats__filters__periods__30d
import tech.ghemotoc.ui.resources.storyStats__filters__periods__7d
import tech.ghemotoc.ui.resources.storyStats__filters__periods__90d
import tech.ghemotoc.ui.resources.storyStats__filters__periods__sinceStart
import tech.ghemotoc.ui.resources.storyStats__filters__periods__twoDates
import tech.ghemotoc.ui.resources.storyStats__sources__names__discover
import tech.ghemotoc.ui.resources.storyStats__sources__names__other
import tech.ghemotoc.ui.resources.storyStats__sources__names__profile
import tech.ghemotoc.ui.resources.storyStats__sources__names__search
import tech.ghemotoc.ui.resources.storyStats__sources__names__shared_link
import tech.ghemotoc.ui.resources.storyStats__sources__names__tags
import tech.ghemotoc.ui.resources.storyStats__totals__same
import tech.ghemotoc.ui.resources.yourWriting__dashboard__totals__down
import tech.ghemotoc.ui.resources.yourWriting__dashboard__totals__up
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.story.interfaceLanguage

/** What a country's code is for the ones that are put together. */
private const val OTHER = "other"

/** The name of a period. */
internal val StatsPeriod.words: StringResource
    get() = when (this) {
        StatsPeriod.LastSevenDays -> Res.string.storyStats__filters__periods__7d
        StatsPeriod.LastThirtyDays -> Res.string.storyStats__filters__periods__30d
        StatsPeriod.LastNinetyDays -> Res.string.storyStats__filters__periods__90d
        StatsPeriod.LastTwelveMonths -> Res.string.storyStats__filters__periods__12m
        StatsPeriod.SinceChapterOne -> Res.string.storyStats__filters__periods__sinceStart
        StatsPeriod.TwoDates -> Res.string.storyStats__filters__periods__twoDates
    }

/** How the page writes a number. @property fewerThanFive stands for a number too small to tell. */
internal class StatsWords(val language: String, val fewerThanFive: String) {
    /** "1,034", or "fewer than 5". */
    fun count(number: Int?): String = number?.let { groupedNumber(it, language) } ?: fewerThanFive
}

/** The words in the app's language. */
@Composable
internal fun rememberStatsWords(): StatsWords {
    val language = interfaceLanguage()
    val fewer = stringResource(Res.string.storyStats__fewerThanFive)
    return remember(language, fewer) { StatsWords(language, fewer) }
}

/** "41%", or "fewer than 5". */
@Composable
internal fun StatsWords.percent(percent: Int?): String =
    if (percent == null) fewerThanFive else stringResource(Res.string.appStats__percent, percent.toString())

/** "1,034 · up 18%"; without a change the number alone. */
@Composable
internal fun StatsWords.compared(now: Int?, change: Double?): String {
    if (change == null) return count(now)
    val size = abs(change.roundToInt()).toString()
    val words = when {
        size == "0" -> stringResource(Res.string.storyStats__totals__same)
        change > 0 -> stringResource(Res.string.yourWriting__dashboard__totals__up, size)
        else -> stringResource(Res.string.yourWriting__dashboard__totals__down, size)
    }
    return metaLine(count(now), words)
}

/** "42 likes" for a count, with "fewer than 5" in place of a small one. */
@Composable
internal fun StatsWords.counted(kind: PluralStringResource, number: Int?): String =
    // Under five there are several, so the words follow the number five.
    pluralStringResource(kind, number ?: FIVE, count(number))

/** "9.4 likes" for a rate. */
@Composable
internal fun StatsWords.rate(kind: PluralStringResource, rate: Double): String {
    val text = rateText(rate)
    // A fraction takes the words of two: "1.5 likes".
    return pluralStringResource(kind, text.toIntOrNull() ?: 2, decimalText(text, language))
}

private const val FIVE = 5

/** "Chapter 3". */
@Composable
internal fun chapterName(position: Int): String = stringResource(Res.string.storyStats__chapters__chapterNumber, position)

/** The name of a country, or "Other countries". */
@Composable
internal fun StatsWords.country(code: String): String =
    if (code == OTHER) stringResource(Res.string.storyStats__countries__other) else countryName(code, language)

/** A language by its own name, with a capital first letter: "Română". */
internal fun ownLanguageName(code: String): String = languageName(code, code).replaceFirstChar { it.uppercase() }

/** Where a read started; a place newer than this app counts as another one. */
@Composable
internal fun sourceName(source: String): String = stringResource(sourceNames[source] ?: Res.string.storyStats__sources__names__other)

private val sourceNames = mapOf(
    "discover" to Res.string.storyStats__sources__names__discover,
    "search" to Res.string.storyStats__sources__names__search,
    "tags" to Res.string.storyStats__sources__names__tags,
    "shared_link" to Res.string.storyStats__sources__names__shared_link,
    "profile" to Res.string.storyStats__sources__names__profile,
)
