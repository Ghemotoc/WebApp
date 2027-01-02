/*
 * Draws what stands around a story, below its chapters: "Ranked", "More like this", more by the
 * writer and stories like this one (S1-E16-107; the website's StoryMainColumn and StorySuggestions).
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
import tech.ghemotoc.ui.resources.discovery__suggestions__whyMoreBy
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

/** Adds the sections that have something to show, in the website's order. */
internal fun LazyListScope.storyAround(around: StoryAround, writerName: @Composable () -> String, actions: AroundActions) {
    if (around.tagRanks.isNotEmpty() || around.categoryPlace != null) {
        item(key = "ranked") { RankedSection(around, actions) }
    }
    if (around.links.isNotEmpty()) item(key = "more-like-this") { LinksSection(around, actions) }
    if (around.moreByWriter.isNotEmpty()) {
        item(key = "more-by") {
            CoversSection(
                stringResource(Res.string.discovery__suggestions__moreBy, writerName()),
                stringResource(Res.string.discovery__suggestions__whyMoreBy),
                around.moreByWriter,
                actions,
            )
        }
    }
    if (around.likeThis.isNotEmpty()) {
        item(key = "like-this") {
            CoversSection(
                stringResource(Res.string.discovery__suggestions__likeThis),
                stringResource(Res.string.discovery__suggestions__whyLikeThis),
                around.likeThis,
                actions,
            )
        }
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

/** One row per list that holds the story, named "Fiction · Romance · Dark". */
@Composable
private fun LinksSection(around: StoryAround, actions: AroundActions) {
    val language = interfaceLanguage()
    PageSection(top = GhemotocSpace.section) {
        Column {
            SectionTitle(stringResource(Res.string.reading__storyPage__moreLikeThis))
            val rows = around.links.mapNotNull { link ->
                val category = link.categorySlug?.let { categoryName(it) }?.let { stringResource(it) }
                val genre = around.genres.firstOrNull { it.slug == link.genreSlug }?.nameIn(language)
                val mood = around.moods.firstOrNull { it.slug == link.moodSlug }?.nameIn(language)
                // A name that couldn't be read would send the reader to an unnamed list.
                val isNamed = (link.genreSlug == null || genre != null) && (link.moodSlug == null || mood != null)
                val words = listOfNotNull(category, genre, mood).joinToString(" · ")
                (link to words).takeIf { isNamed && words.isNotEmpty() }
            }
            rows.forEachIndexed { index, (link, words) ->
                val row = @Composable {
                    SettingRow(words, onOpen = { link.listKey?.let { actions.openList(link.listKind, it, link.moodSlug) } })
                }
                if (index == rows.lastIndex) LastRow(row) else row()
            }
        }
    }
}

/** A title, why the row is there, and the covers. */
@Composable
private fun CoversSection(title: String, why: String, stories: List<StoryCardAnswer>, actions: AroundActions) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        PageSection(top = GhemotocSpace.section) {
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
                SectionTitle(title)
                Text(why, style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
            }
        }
        ShelfCovers(stories) { actions.openStory(it.slug) }
    }
}
