/*
 * Draws what stands around a story, below its chapters: "Ranked", more by the writer and
 * stories like this one with the lists that hold it (S1-E16-107; the website's StoryMainColumn and StorySuggestions).
 * Who calls it: StoryPage.
 * What it calls next: SettingRow for a row, ShelfCovers for covers.
 */
package tech.ghemotoc.ui.story

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.discovery__suggestions__likeThis
import tech.ghemotoc.ui.resources.discovery__suggestions__moreBy
import tech.ghemotoc.ui.resources.discovery__suggestions__whyLikeThis
import tech.ghemotoc.ui.resources.reading__storyPage__moreLikeThis
import tech.ghemotoc.ui.resources.reading__storyPage__rankBadge
import tech.ghemotoc.ui.resources.reading__storyPage__rankOf
import tech.ghemotoc.ui.resources.reading__storyPage__rankedHeading
import tech.ghemotoc.ui.resources.reading__storyPage__rankingPlace
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.stories.ShelfCovers
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** What a tap in these sections opens. */
class AroundActions(
    val openList: (kind: StoryListKind, key: String, mood: String?) -> Unit,
    val openStory: (storySlug: String) -> Unit,
)

/** Adds the sections that have something to show: rank, more by the writer, stories like this. */
internal fun LazyListScope.storyAround(around: StoryAround, writerName: @Composable () -> String, actions: AroundActions) {
    if (around.tagRanks.isNotEmpty() || around.categoryPlace != null) {
        item(key = "ranked") { RankedSection(around, actions) }
    }
    if (around.moreByWriter.isNotEmpty()) {
        item(key = "more-by") { MoreBySection(writerName(), around.moreByWriter, actions) }
    }
    if (around.likeThis.isNotEmpty() || around.links.isNotEmpty()) {
        item(key = "like-this") { LikeThisSection(around, actions) }
    }
}

/** "#3 in fantasy, of 120" for each badge, then the place in the kind of writing. */
@Composable
private fun RankedSection(around: StoryAround, actions: AroundActions) {
    PageSection(top = GhemotocSpace.section) {
        Column {
            SectionTitle(stringResource(Res.string.reading__storyPage__rankedHeading))
            val place = around.categoryPlace
            around.tagRanks.forEachIndexed { index, rank ->
                val row = @Composable {
                    SettingRow(
                        stringResource(Res.string.reading__storyPage__rankBadge, rank.rank.toString(), rank.tagName),
                        onOpen = { actions.openList(StoryListKind.Tag, rank.tagName, null) },
                        value = stringResource(Res.string.reading__storyPage__rankOf, rank.storiesInTag.toString()),
                    )
                }
                if (place == null && index == around.tagRanks.lastIndex) LastRow(row) else row()
            }
            val category = place?.let { categoryName(it.categorySlug) }
            if (place != null && category != null) {
                LastRow {
                    SettingRow(
                        stringResource(
                            Res.string.reading__storyPage__rankingPlace,
                            place.place.toString(),
                            stringResource(category),
                        ),
                        onOpen = { actions.openList(StoryListKind.Category, place.categorySlug, null) },
                    )
                }
            }
        }
    }
}

/** "More by X" and the covers. The heading says why they are here, so there is no second line. */
@Composable
private fun MoreBySection(writerName: String, stories: List<StoryCardAnswer>, actions: AroundActions) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        PageSection(top = GhemotocSpace.section) {
            SectionTitle(stringResource(Res.string.discovery__suggestions__moreBy, writerName))
        }
        ShelfCovers(stories) { actions.openStory(it.slug) }
    }
}

/**
 * One section for everything that is like this story: the covers, then a row for each list that holds
 * it. With covers it is "Stories like this" and says why they are here. Without covers it holds only
 * the rows and is called "More like this". Draws nothing when neither has anything to show.
 */
@Composable
private fun LikeThisSection(around: StoryAround, actions: AroundActions) {
    val rows = listRows(around)
    val hasCovers = around.likeThis.isNotEmpty()
    if (!hasCovers && rows.isEmpty()) return
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        PageSection(top = GhemotocSpace.section) {
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
                if (hasCovers) {
                    SectionTitle(stringResource(Res.string.discovery__suggestions__likeThis))
                    Text(
                        stringResource(Res.string.discovery__suggestions__whyLikeThis),
                        style = GhemotocText.meta,
                        color = GhemotocTokens.colors.meta,
                    )
                } else {
                    SectionTitle(stringResource(Res.string.reading__storyPage__moreLikeThis))
                    ListRows(rows, actions)
                }
            }
        }
        if (hasCovers) {
            ShelfCovers(around.likeThis) { actions.openStory(it.slug) }
            if (rows.isNotEmpty()) PageSection(top = GhemotocSpace.none) { ListRows(rows, actions) }
        }
    }
}

/** The lists that hold the story, each with its name, such as "Fiction · Romance · Dark". */
@Composable
private fun listRows(around: StoryAround): List<Pair<StoryListLink, String>> {
    val language = interfaceLanguage()
    return around.links.mapNotNull { link ->
        val category = link.categorySlug?.let { categoryName(it) }?.let { stringResource(it) }
        val genre = around.genres.firstOrNull { it.slug == link.genreSlug }?.nameIn(language)
        val mood = around.moods.firstOrNull { it.slug == link.moodSlug }?.nameIn(language)
        // A name that couldn't be read would send the reader to an unnamed list.
        val isNamed = (link.genreSlug == null || genre != null) && (link.moodSlug == null || mood != null)
        val words = listOfNotNull(category, genre, mood).joinToString(" · ")
        (link to words).takeIf { isNamed && words.isNotEmpty() }
    }
}

/** One row per list. A tap opens that list. */
@Composable
private fun ListRows(rows: List<Pair<StoryListLink, String>>, actions: AroundActions) {
    Column {
        rows.forEachIndexed { index, (link, words) ->
            val row = @Composable {
                SettingRow(words, onOpen = { link.listKey?.let { actions.openList(link.listKind, it, link.moodSlug) } })
            }
            if (index == rows.lastIndex) LastRow(row) else row()
        }
    }
}
