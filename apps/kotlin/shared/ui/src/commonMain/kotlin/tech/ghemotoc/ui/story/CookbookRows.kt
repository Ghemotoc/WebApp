/*
 * The recipes on a cookbook's page: two filters, the heading and a row for each (S1-E16-26; board
 * K05; the website's CookbookContents).
 * Who calls it: StoryPage, in place of storyChapters; ContentsScreen uses the row.
 * What it calls next: Cookbook.kt for which rows show; the reader and Contents through StoryActions.
 */
package tech.ghemotoc.ui.story

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.saveable.listSaver
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.StoryPageChapterAnswer
import tech.ghemotoc.ui.components.Chip
import tech.ghemotoc.ui.components.ChipRow
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.reader.dietName
import tech.ghemotoc.ui.reader.difficultyName
import tech.ghemotoc.ui.reader.minutesText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.recipes__contents__count__recipes
import tech.ghemotoc.ui.resources.recipes__contents__count__steps
import tech.ghemotoc.ui.resources.recipes__contents__filters__recipes
import tech.ghemotoc.ui.resources.recipes__contents__filters__steps
import tech.ghemotoc.ui.resources.recipes__contents__heading__recipes
import tech.ghemotoc.ui.resources.recipes__contents__heading__steps
import tech.ghemotoc.ui.resources.recipes__contents__noMatch__recipes
import tech.ghemotoc.ui.resources.recipes__contents__noMatch__steps
import tech.ghemotoc.ui.resources.recipes__contents__showMore
import tech.ghemotoc.ui.resources.recipes__contents__total
import tech.ghemotoc.ui.resources.recipes__contents__under30
import tech.ghemotoc.ui.resources.recipes__diets__vegetarian
import tech.ghemotoc.ui.stories.keptTogether
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Keeps the filters while the reader is in a recipe; plain values, because the iPhone keeps only those. */
internal val CookbookFiltersSaver = listSaver<CookbookFilters, Boolean>(
    save = { listOf(it.isVegetarian, it.isQuick) },
    restore = { (isVegetarian, isQuick) -> CookbookFilters(isVegetarian, isQuick) },
)

/** What the reader chose on the page, and how they change it. */
internal class CookbookView(
    val filters: CookbookFilters,
    val onFilter: (CookbookFilters) -> Unit,
    val isOpen: Boolean,
    val onUnfold: () -> Unit,
)

/** The filters, the heading beside the link to Contents, and the rows or a line when none is left. */
internal fun LazyListScope.cookbookChapters(kind: CookbookKind, content: StoryPageContent, actions: StoryActions, view: CookbookView) {
    val chapters = content.story.chapters
    item(key = "cookbook-filters") { PageSection { CookbookChips(kind, view.filters, view.onFilter) } }
    item(key = "chapters-heading") {
        PageSection { ChaptersHeading(stringResource(kind.heading), onOpenContents = actions.openContents) }
    }
    val rows = cookbookRows(chapters, view.filters, view.isOpen)
    pageRows(rows, key = { it.code }) { chapter ->
        CookbookRow(chapter, content, isHere = false, hasLine = true, onOpen = { actions.openChapter(chapter.code) })
    }
    if (rows.isEmpty()) item(key = "no-match") { PageSection { NoMatch(kind) } }
    val hidden = chapters.size - rows.size
    if (hidden > 0 && !view.filters.isOn) {
        item(key = "show-more") {
            PageSection { LinkButton(pluralStringResource(Res.plurals.recipes__contents__showMore, hidden, hidden), view.onUnfold) }
        }
    }
}

/** "Recipes" or "Steps". */
private val CookbookKind.heading
    get() = when (this) {
        CookbookKind.RECIPES -> Res.string.recipes__contents__heading__recipes
        CookbookKind.STEPS -> Res.string.recipes__contents__heading__steps
    }

/** "24 recipes" or "8 guides"; the page's facts say it in place of "24 chapters". */
@Composable
internal fun laidOutCountLine(kind: CookbookKind, count: Int): String {
    val words = when (kind) {
        CookbookKind.RECIPES -> Res.plurals.recipes__contents__count__recipes
        CookbookKind.STEPS -> Res.plurals.recipes__contents__count__steps
    }
    return pluralStringResource(words, count, count)
}

/** Vegetarian, only where there are recipes, and Under 30 min. */
@Composable
private fun CookbookChips(kind: CookbookKind, filters: CookbookFilters, onFilter: (CookbookFilters) -> Unit) {
    val label = when (kind) {
        CookbookKind.RECIPES -> Res.string.recipes__contents__filters__recipes
        CookbookKind.STEPS -> Res.string.recipes__contents__filters__steps
    }
    val spoken = stringResource(label)
    ChipRow(Modifier.fillMaxWidth().semantics { contentDescription = spoken }, Alignment.CenterHorizontally) {
        if (kind == CookbookKind.RECIPES) {
            Chip(stringResource(Res.string.recipes__diets__vegetarian), filters.isVegetarian) {
                onFilter(filters.copy(isVegetarian = !filters.isVegetarian))
            }
        }
        Chip(stringResource(Res.string.recipes__contents__under30).keptTogether(), filters.isQuick) {
            onFilter(filters.copy(isQuick = !filters.isQuick))
        }
    }
}

/**
 * "1. Sour cherry jam", "Vegan · Gluten free" and "1 h 20 min". A chapter in prose, such as an
 * introduction, is a row like any other.
 *
 * @param isHere true for the recipe being read, which Contents marks.
 * @param hasLine false in Contents, where a row has its name and time only.
 */
@Composable
internal fun CookbookRow(
    chapter: StoryPageChapterAnswer,
    content: StoryPageContent,
    isHere: Boolean,
    hasLine: Boolean,
    onOpen: () -> Unit,
) {
    val place = if (isHere) ChapterPlace.HERE else ChapterPlace.AHEAD
    // A draft says so, and the open recipe says "You are here": both matter more than the time.
    val saysMore = isHere || chapter.status != StoryPageChapterAnswer.Status.PUBLISHED
    val end = if (saysMore) chapterEnd(chapter, place) else timeEnd(chapter)
    ChapterRow(chapter, content.story, place, onOpen, line = if (hasLine) dietOrLevel(chapter) else null, end = end)
}

/** "1 h 20 min", or nothing: when it came out would read as a cooking time ("1 mo"). */
@Composable
private fun timeEnd(chapter: StoryPageChapterAnswer): RowEnd? {
    val minutes = minutesText(chapter.layoutSummary?.totalMinutes ?: return null)
    return RowEnd(minutes, "${stringResource(Res.string.recipes__contents__total)} $minutes")
}

/** "Vegan · Gluten free" for a recipe, "Some practice" for a guide, or null when the writer said neither. */
@Composable
private fun dietOrLevel(chapter: StoryPageChapterAnswer): String? {
    val summary = chapter.layoutSummary ?: return null
    val level = summary.level?.let { stringResource(difficultyName(it)) }
    val diets = summary.diets.map { stringResource(dietName(it)).keptTogether() }
    return metaLine(level, *diets.toTypedArray()).ifEmpty { null }
}

/** One line in place of the rows. */
@Composable
private fun NoMatch(kind: CookbookKind) {
    val words = when (kind) {
        CookbookKind.RECIPES -> Res.string.recipes__contents__noMatch__recipes
        CookbookKind.STEPS -> Res.string.recipes__contents__noMatch__steps
    }
    Text(stringResource(words), style = GhemotocText.body, color = GhemotocTokens.colors.body)
}
