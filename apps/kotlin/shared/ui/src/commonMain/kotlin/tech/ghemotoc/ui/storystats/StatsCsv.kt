/*
 * The text of the Story stats file (S1-E16-38; the website's
 * src/features/story-stats/lib/statsCsv.ts, story PREMIUM-4).
 *
 * The file holds the same totals as the page, no more: "fewer than 5" stays words, and there is no
 * user ID or reader in it. It is made on the phone; nothing is uploaded.
 * Who calls it: the Download CSV row. Tested in StatsRulesTest.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.storystats

import tech.ghemotoc.core.api.StoryStats

/** Tells a spreadsheet that the file is UTF-8, so ș and ț open correctly. */
private const val BYTE_ORDER_MARK = "\uFEFF"

/** Letters no phone or computer takes in a file's name. */
private val notInFileNames = Regex("""[\\/:*?"<>|]+""")

/**
 * The words of the file, in the app's language.
 *
 * @property headings the names of the three columns.
 * @property chapterName "Chapter 3" for 3.
 * @property countryName the name of a country's code, or of "other".
 * @property languageName the name of a language's code.
 * @property sourceName the name of a place reads come from.
 */
class StatsCsvWords(
    val headings: List<String>,
    val fewerThanFive: String,
    val sections: Sections,
    val totals: Totals,
    val saves: Saves,
    val chapterName: (Int) -> String,
    val countryName: (String) -> String,
    val languageName: (String) -> String,
    val sourceName: (String) -> String,
) {
    /** The names of the sections. */
    class Sections(
        val totals: String,
        val chapters: String,
        val countries: String,
        val editions: String,
        val sources: String,
        val saves: String,
    )

    /** The names of the totals; a chapter's use the same ones. */
    class Totals(
        val reads: String,
        val finished: String,
        val likes: String,
        val comments: String,
        val followers: String,
        val shares: String,
    )

    /** The names of the ways to keep a story. */
    class Saves(
        val bookshelves: String,
        val savedForLater: String,
        val library: String,
        val shares: String,
        val quoteCards: String,
    )
}

/** The file's text: a line of headings, then one line for each total. */
fun statsCsvText(stats: StoryStats, words: StatsCsvWords): String {
    val lines = listOf(words.headings) + totalLines(stats, words) + chapterLines(stats, words) + listLines(stats, words)
    return BYTE_ORDER_MARK + lines.joinToString("\r\n") { cells -> cells.joinToString(",") { quoted(it) } }
}

/** [name] without the letters a file's name can't have. */
fun statsFileName(name: String): String = name.replace(notInFileNames, " ")

/** A cell in quotes when it holds a comma, a quote or a line break (RFC 4180). */
private fun quoted(cell: String): String =
    if (cell.any { it in ",\"\r\n" }) "\"${cell.replace("\"", "\"\"")}\"" else cell

/** One line of the file. */
private fun StatsCsvWords.line(section: String, item: String, value: Int?): List<String> =
    listOf(section, item, value?.toString() ?: fewerThanFive)

private fun totalLines(stats: StoryStats, words: StatsCsvWords): List<List<String>> {
    val totals = stats.totals
    return listOf(
        words.totals.reads to totals.reads.now,
        words.totals.finished to totals.finished.now,
        words.totals.likes to totals.likes.now,
        words.totals.comments to totals.comments.now,
        words.totals.followers to totals.followers.now,
        words.totals.shares to totals.shares.now,
    ).map { (name, value) -> words.line(words.sections.totals, name, value) }
}

/** The reads, likes and comments of each chapter. */
private fun chapterLines(stats: StoryStats, words: StatsCsvWords): List<List<String>> = stats.chapters.flatMap { chapter ->
    val name = "${chapter.storyTitle} · ${words.chapterName(chapter.position)}"
    listOf(
        words.totals.reads to chapter.reads,
        words.totals.likes to chapter.likes,
        words.totals.comments to chapter.comments,
    ).map { (kind, value) -> words.line(words.sections.chapters, "$name · $kind", value) }
}

/** The premium lists, for a writer who has them. */
private fun listLines(stats: StoryStats, words: StatsCsvWords): List<List<String>> {
    val countries = stats.countries.orEmpty().map { words.line(words.sections.countries, words.countryName(it.country), it.reads) }
    val editions = stats.editions.orEmpty().map { words.line(words.sections.editions, words.languageName(it.language), it.reads) }
    val sources = stats.sources.orEmpty().map { words.line(words.sections.sources, words.sourceName(it.source), it.reads) }
    val saves = stats.saves?.let { saves ->
        listOf(
            words.saves.bookshelves to saves.bookshelves,
            words.saves.savedForLater to saves.savedForLater,
            words.saves.library to saves.library,
            words.saves.shares to saves.shares,
            words.saves.quoteCards to saves.quoteCards,
        ).map { (name, value) -> words.line(words.sections.saves, name, value) }
    }
    return countries + editions + sources + saves.orEmpty()
}
