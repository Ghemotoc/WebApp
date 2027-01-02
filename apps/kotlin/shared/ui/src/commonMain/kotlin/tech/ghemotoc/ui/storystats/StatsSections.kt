/*
 * The numbers of Story stats, one group under the other (S1-E16-38; boards D22 and D23). A writer
 * without the premium numbers sees the totals and the chapters, as on the website. For every story
 * the followers over time stand under the totals (S1-E16-108).
 * Who calls it: StoryStatsScreen.
 * What it calls next: SettingsGroup and SettingRow; ReadThroughBars and FollowersGroup; StatsWords for every number.
 */
package tech.ghemotoc.ui.storystats

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.StoryStats
import tech.ghemotoc.core.rules.CalendarDay
import tech.ghemotoc.data.PickedTime
import tech.ghemotoc.data.StatsDays
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStats__compared
import tech.ghemotoc.ui.resources.appStats__romanianTime
import tech.ghemotoc.ui.resources.reading__storyPage__comments
import tech.ghemotoc.ui.resources.reading__storyPage__likes
import tech.ghemotoc.ui.resources.reading__storyPage__reads
import tech.ghemotoc.ui.resources.storyStats__chapters__empty
import tech.ghemotoc.ui.resources.storyStats__chapters__heading
import tech.ghemotoc.ui.resources.storyStats__chapters__showEarlier
import tech.ghemotoc.ui.resources.storyStats__chapters__showFewer
import tech.ghemotoc.ui.resources.storyStats__countries__heading
import tech.ghemotoc.ui.resources.storyStats__editions__heading
import tech.ghemotoc.ui.resources.storyStats__hours__best
import tech.ghemotoc.ui.resources.storyStats__hours__empty
import tech.ghemotoc.ui.resources.storyStats__hours__heading
import tech.ghemotoc.ui.resources.storyStats__listEmpty
import tech.ghemotoc.ui.resources.storyStats__rates__heading
import tech.ghemotoc.ui.resources.storyStats__saves__bookshelves
import tech.ghemotoc.ui.resources.storyStats__saves__heading
import tech.ghemotoc.ui.resources.storyStats__saves__library
import tech.ghemotoc.ui.resources.storyStats__saves__quoteCards
import tech.ghemotoc.ui.resources.storyStats__saves__savedForLater
import tech.ghemotoc.ui.resources.storyStats__saves__shares
import tech.ghemotoc.ui.resources.storyStats__sources__heading
import tech.ghemotoc.ui.resources.storyStats__totals__comments
import tech.ghemotoc.ui.resources.storyStats__totals__finished
import tech.ghemotoc.ui.resources.storyStats__totals__finishedPercent
import tech.ghemotoc.ui.resources.storyStats__totals__followers
import tech.ghemotoc.ui.resources.storyStats__totals__followersFree
import tech.ghemotoc.ui.resources.storyStats__totals__heading
import tech.ghemotoc.ui.resources.storyStats__totals__likes
import tech.ghemotoc.ui.resources.storyStats__totals__reads
import tech.ghemotoc.ui.resources.storyStats__totals__shares
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.write.clockText
import tech.ghemotoc.ui.write.weekdayNames

/**
 * What the numbers are drawn from.
 *
 * @property storyTitle the title of the story, or "Every story", for the file's name.
 * @property isEveryStory true when chapters of several stories stand together, so each says whose it is.
 * @property model holds the line of followers, which loads on its own.
 */
internal class StatsPageContent(
    val stats: StoryStats,
    val words: StatsWords,
    val days: StatsDays,
    val storyTitle: String,
    val isEveryStory: Boolean,
    val model: StoryStatsViewModel,
)

/** Every group this writer has, and the file of them last. */
internal fun LazyListScope.statsSections(page: StatsPageContent) {
    numberGroups(page)
    group("download") { StatsDownload(page.stats, page.words, statsFileName(page.storyTitle, page.days)) }
}

private fun LazyListScope.numberGroups(page: StatsPageContent) {
    val stats = page.stats
    if (!stats.deep) {
        group("totals") { FreeTotals(page) }
        followers(page)
        group("chapters") { ChapterRows(page, Res.string.storyStats__chapters__heading) { ChapterCountRow(it, page) } }
        return
    }
    group("totals") { PremiumTotals(page) }
    followers(page)
    // The website has these numbers on its Writing page; the app has one page for numbers.
    group("chapters") { ChapterRows(page, Res.string.storyStats__chapters__heading) { ChapterCountRow(it, page) } }
    group("read-through") { ReadThroughGroup(stats.readThrough, page.words) }
    stats.countries?.let { group("countries") { CountryRows(it, page.words) } }
    // A story in one language has nothing to compare.
    stats.editions?.takeIf { it.size > 1 }?.let { group("editions") { EditionRows(it, page.words) } }
    stats.sources?.let { group("sources") { SourceRows(it, page.words) } }
    stats.hours?.let { group("hours") { BestHour(it) } }
    group("rates") { ChapterRows(page, Res.string.storyStats__rates__heading) { RateRow(it, page) } }
    stats.saves?.let { group("saves") { SaveRows(it, page.words) } }
}

/** The line of followers belongs to the writer, so one story alone has none. */
private fun LazyListScope.followers(page: StatsPageContent) {
    if (page.isEveryStory) group("followers") { FollowersGroup(page.model, page.words) }
}

/** A group with the room above it that sets it apart. */
private fun LazyListScope.group(key: String, content: @Composable () -> Unit) =
    item(key = key) { PageSection(top = GhemotocSpace.huge) { content() } }

/** One name with its number. */
private class StatsLine(val name: String, val value: String)

/** Names with their numbers under a heading. @param hint a small line under them. */
@Composable
private fun StatsGroup(title: StringResource, lines: List<StatsLine>, hint: String? = null) = SettingsGroup(stringResource(title), hint) {
    lines.forEach { row { SettingRow(it.name, onOpen = null, value = it.value) } }
    // A heading over nothing would look like a fault.
    if (lines.isEmpty()) row { HintLine(stringResource(Res.string.storyStats__listEmpty)) }
}

@Composable
private fun FreeTotals(page: StatsPageContent) {
    val totals = page.stats.totals
    val words = page.words
    StatsGroup(
        Res.string.storyStats__totals__heading,
        listOf(
            StatsLine(stringResource(Res.string.storyStats__totals__reads), words.count(totals.reads.now)),
            StatsLine(stringResource(Res.string.storyStats__totals__finishedPercent), words.percent(totals.finishedPercent)),
            StatsLine(stringResource(Res.string.storyStats__totals__shares), words.count(totals.shares.now)),
            StatsLine(stringResource(Res.string.storyStats__totals__followersFree), words.count(totals.followers.now)),
        ),
    )
}

@Composable
private fun PremiumTotals(page: StatsPageContent) {
    val totals = page.stats.totals
    val words = page.words
    val changes = listOf(totals.reads.change, totals.finished.change, totals.likes.change, totals.comments.change, totals.followers.change)
    StatsGroup(
        Res.string.storyStats__totals__heading,
        listOf(
            StatsLine(stringResource(Res.string.storyStats__totals__reads), words.compared(totals.reads.now, totals.reads.change)),
            StatsLine(stringResource(Res.string.storyStats__totals__finished), words.compared(totals.finished.now, totals.finished.change)),
            StatsLine(stringResource(Res.string.storyStats__totals__likes), words.compared(totals.likes.now, totals.likes.change)),
            StatsLine(stringResource(Res.string.storyStats__totals__comments), words.compared(totals.comments.now, totals.comments.change)),
            StatsLine(stringResource(Res.string.storyStats__totals__followers), words.compared(totals.followers.now, totals.followers.change)),
        ),
        hint = if (changes.any { it != null }) stringResource(Res.string.appStats__compared) else null,
    )
}

@Composable
private fun CountryRows(countries: List<StoryStats.CountriesItem>, words: StatsWords) = StatsGroup(
    Res.string.storyStats__countries__heading,
    countries.map { StatsLine(words.country(it.country), words.count(it.reads)) },
)

@Composable
private fun EditionRows(editions: List<StoryStats.EditionsItem>, words: StatsWords) = StatsGroup(
    Res.string.storyStats__editions__heading,
    editions.map { StatsLine(ownLanguageName(it.language), words.count(it.reads)) },
)

@Composable
private fun SourceRows(sources: List<StoryStats.SourcesItem>, words: StatsWords) = StatsGroup(
    Res.string.storyStats__sources__heading,
    sources.map { StatsLine(sourceName(it.source), words.count(it.reads)) },
)

@Composable
private fun SaveRows(saves: StoryStats.Saves, words: StatsWords) = StatsGroup(
    Res.string.storyStats__saves__heading,
    listOf(
        StatsLine(stringResource(Res.string.storyStats__saves__bookshelves), words.count(saves.bookshelves)),
        StatsLine(stringResource(Res.string.storyStats__saves__savedForLater), words.count(saves.savedForLater)),
        StatsLine(stringResource(Res.string.storyStats__saves__library), words.count(saves.library)),
        StatsLine(stringResource(Res.string.storyStats__saves__shares), words.count(saves.shares)),
        StatsLine(stringResource(Res.string.storyStats__saves__quoteCards), words.count(saves.quoteCards)),
    ),
)

/** "Saturday at 20:00 brings the most." */
@Composable
private fun BestHour(hours: List<StoryStats.HoursItem>) = Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
    SectionTitle(stringResource(Res.string.storyStats__hours__heading))
    val best = busiestHour(hours)
    if (best == null) {
        HintLine(stringResource(Res.string.storyStats__hours__empty))
    } else {
        val day = stringResource(weekdayNames[best.weekday - 1])
        PageText(stringResource(Res.string.storyStats__hours__best, day, clockText(PickedTime(NO_DAY, best.hour, minute = 0))))
        HintLine(stringResource(Res.string.appStats__romanianTime))
    }
}

/** The day doesn't show: the hour stands for every week. */
private val NO_DAY = CalendarDay(year = 2026, month = 1, day = 1)

/** The chapters of a book, the last five first; [row] draws one. */
@Composable
private fun ChapterRows(page: StatsPageContent, title: StringResource, row: @Composable (StoryStats.ChaptersItem) -> Unit) {
    val chapters = page.stats.chapters
    val folded = chaptersFoldedAway(chapters.size)
    // Each group opens its own earlier chapters, and another story starts folded again.
    var showsEarlier by rememberSaveable(page.storyTitle) { mutableStateOf(false) }
    SettingsGroup(stringResource(title)) {
        if (chapters.isEmpty()) row { HintLine(stringResource(Res.string.storyStats__chapters__empty)) }
        if (folded > 0) {
            row {
                val words = if (showsEarlier) {
                    stringResource(Res.string.storyStats__chapters__showFewer)
                } else {
                    stringResource(Res.string.storyStats__chapters__showEarlier, folded)
                }
                SettingRow(words, onOpen = { showsEarlier = !showsEarlier }, hasArrow = false, color = GhemotocTokens.colors.link)
            }
        }
        chapters.drop(if (showsEarlier) 0 else folded).forEach { chapter -> row { row(chapter) } }
    }
}

/** "Chapter 1", its likes and comments, and its reads. */
@Composable
private fun ChapterCountRow(chapter: StoryStats.ChaptersItem, page: StatsPageContent) {
    val words = page.words
    val likes = words.counted(Res.plurals.reading__storyPage__likes, chapter.likes)
    val comments = words.counted(Res.plurals.reading__storyPage__comments, chapter.comments)
    ListRow(
        chapterName(chapter.position),
        line = metaLine(page.storyOf(chapter), "$likes, $comments"),
        look = titleLook(),
        onOpen = null,
        end = RowEnd(words.counted(Res.plurals.reading__storyPage__reads, chapter.reads)),
    )
}

/** "9 likes, 10 comments" for every hundred reads of a chapter. */
@Composable
private fun RateRow(chapter: StoryStats.ChaptersItem, page: StatsPageContent) {
    val words = page.words
    val likes = chapter.likesPer100?.let { words.rate(Res.plurals.reading__storyPage__likes, it) }
    val comments = chapter.commentsPer100?.let { words.rate(Res.plurals.reading__storyPage__comments, it) }
    val rates = listOfNotNull(likes, comments).joinToString(", ").ifEmpty { words.fewerThanFive }
    val story = page.storyOf(chapter)
    // Beside a story's title there is no room for them at the end.
    if (story == null) {
        SettingRow(chapterName(chapter.position), onOpen = null, value = rates)
    } else {
        SettingRow(chapterName(chapter.position), onOpen = null, line = metaLine(story, rates))
    }
}

/** Whose chapter it is, where chapters of several stories stand together. */
private fun StatsPageContent.storyOf(chapter: StoryStats.ChaptersItem): String? = chapter.storyTitle.takeIf { isEveryStory }
