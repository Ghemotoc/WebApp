/*
 * The words of the Story stats file in the app's language (S1-E16-38; the website's
 * StatsDownloadButton.tsx).
 * Who calls it: the Download CSV row under the numbers.
 * What it calls next: the website's own texts of the page; statsCsvText() writes the file with them.
 */
package tech.ghemotoc.ui.storystats

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.StoryStats
import tech.ghemotoc.data.StatsDays
import tech.ghemotoc.data.written
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.storyStats__csv__chapters
import tech.ghemotoc.ui.resources.storyStats__csv__countries
import tech.ghemotoc.ui.resources.storyStats__csv__editions
import tech.ghemotoc.ui.resources.storyStats__csv__item
import tech.ghemotoc.ui.resources.storyStats__csv__saves
import tech.ghemotoc.ui.resources.storyStats__csv__section
import tech.ghemotoc.ui.resources.storyStats__csv__sources
import tech.ghemotoc.ui.resources.storyStats__csv__totals
import tech.ghemotoc.ui.resources.storyStats__csv__value
import tech.ghemotoc.ui.resources.storyStats__fileName
import tech.ghemotoc.ui.resources.storyStats__saves__bookshelves
import tech.ghemotoc.ui.resources.storyStats__saves__library
import tech.ghemotoc.ui.resources.storyStats__saves__quoteCards
import tech.ghemotoc.ui.resources.storyStats__saves__savedForLater
import tech.ghemotoc.ui.resources.storyStats__saves__shares
import tech.ghemotoc.ui.resources.storyStats__totals__comments
import tech.ghemotoc.ui.resources.storyStats__totals__finished
import tech.ghemotoc.ui.resources.storyStats__totals__followers
import tech.ghemotoc.ui.resources.storyStats__totals__likes
import tech.ghemotoc.ui.resources.storyStats__totals__reads
import tech.ghemotoc.ui.resources.storyStats__totals__shares

/** The file's words. [stats] says which chapters, countries, languages and places need a name. */
@Composable
internal fun statsCsvWords(stats: StoryStats, words: StatsWords): StatsCsvWords {
    // The names are looked up here, because the file is written after a tap, outside the page.
    val chapters = stats.chapters.map { it.position }.distinct().associateWith { chapterName(it) }
    val countries = stats.countries.orEmpty().associate { it.country to words.country(it.country) }
    val sources = stats.sources.orEmpty().associate { it.source to sourceName(it.source) }
    return StatsCsvWords(
        headings = listOf(
            stringResource(Res.string.storyStats__csv__section),
            stringResource(Res.string.storyStats__csv__item),
            stringResource(Res.string.storyStats__csv__value),
        ),
        fewerThanFive = words.fewerThanFive,
        sections = sectionWords(),
        totals = totalWords(),
        saves = saveWords(),
        chapterName = chapters::getValue,
        countryName = countries::getValue,
        languageName = ::ownLanguageName,
        sourceName = sources::getValue,
    )
}

/** "Harbor lights stats 2026-11-29 to 2026-12-28.csv". @param title the story's title, or "Every story". */
@Composable
internal fun statsFileName(title: String, days: StatsDays): String =
    statsFileName(stringResource(Res.string.storyStats__fileName, title, days.first.written(), days.last.written()))

@Composable
private fun sectionWords() = StatsCsvWords.Sections(
    totals = stringResource(Res.string.storyStats__csv__totals),
    chapters = stringResource(Res.string.storyStats__csv__chapters),
    countries = stringResource(Res.string.storyStats__csv__countries),
    editions = stringResource(Res.string.storyStats__csv__editions),
    sources = stringResource(Res.string.storyStats__csv__sources),
    saves = stringResource(Res.string.storyStats__csv__saves),
)

@Composable
private fun totalWords() = StatsCsvWords.Totals(
    reads = stringResource(Res.string.storyStats__totals__reads),
    finished = stringResource(Res.string.storyStats__totals__finished),
    likes = stringResource(Res.string.storyStats__totals__likes),
    comments = stringResource(Res.string.storyStats__totals__comments),
    followers = stringResource(Res.string.storyStats__totals__followers),
    shares = stringResource(Res.string.storyStats__totals__shares),
)

@Composable
private fun saveWords() = StatsCsvWords.Saves(
    bookshelves = stringResource(Res.string.storyStats__saves__bookshelves),
    savedForLater = stringResource(Res.string.storyStats__saves__savedForLater),
    library = stringResource(Res.string.storyStats__saves__library),
    shares = stringResource(Res.string.storyStats__saves__shares),
    quoteCards = stringResource(Res.string.storyStats__saves__quoteCards),
)
