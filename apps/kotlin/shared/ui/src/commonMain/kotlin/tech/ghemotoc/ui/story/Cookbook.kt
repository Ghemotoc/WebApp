/*
 * The rules of a cookbook's page: when a story's chapters become "Recipes" or "Steps", and which of
 * them the two filters keep (S1-E16-26; board K05; Kotlin port of the website's
 * src/features/reading/lib/cookbookContents.ts).
 * Who calls it: the story page (CookbookRows, StoryHero, StoryButtons) and Contents.
 * What it calls next: nothing; every function here is plain and tested in CookbookTest.
 */
package tech.ghemotoc.ui.story

import tech.ghemotoc.core.api.HowToFields
import tech.ghemotoc.core.api.LayoutSummaryAnswer
import tech.ghemotoc.core.api.RecipeFields.DietItem
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.core.api.StoryPageChapterAnswer

/** "Under 30 min" keeps a recipe whose whole time is below this. */
private const val QUICK_MINUTES = 30

/** How many recipes the page shows before "Show 14 more", as on the website. */
private const val FOLDED_ROWS = 10

/** What a cookbook calls its chapters. */
enum class CookbookKind(internal val layout: String) {
    /** The book has at least one recipe. */
    RECIPES("recipe"),

    /** The laid-out chapters are all how-to guides. */
    STEPS("how_to"),
}

/** The filters above the recipes. */
data class CookbookFilters(val isVegetarian: Boolean = false, val isQuick: Boolean = false) {
    /** True while the list is shorter than the book. */
    val isOn: Boolean get() = isVegetarian || isQuick
}

/** Which kind of cookbook a story is, or null for any other story. */
val StoryPageAnswer.cookbook: CookbookKind?
    get() = CookbookKind.entries.firstOrNull { kind -> chapters.any { it.layout == kind.layout } }

/** How many recipes, or guides, a reader can open; an introduction isn't counted. */
fun StoryPageAnswer.laidOutCount(kind: CookbookKind): Int = publishedChapters.count { it.layout == kind.layout }

/** Where "Start cooking" goes: the first recipe, past any introduction. Null for any other story. */
val StoryPageAnswer.firstRecipe: String?
    get() = publishedChapters.firstOrNull { it.layout == CookbookKind.RECIPES.layout }?.code

/** The diets the writer ticked; a word this version doesn't know is left out. */
val LayoutSummaryAnswer.diets: List<DietItem>
    get() = diet.orEmpty().mapNotNull { word -> DietItem.entries.firstOrNull { it.name.equals(word, ignoreCase = true) } }

/** How hard a guide is, or null when the writer didn't say. */
val LayoutSummaryAnswer.level: HowToFields.Difficulty?
    get() = HowToFields.Difficulty.entries.firstOrNull { it.name.equals(difficulty, ignoreCase = true) }

/**
 * The chapters the page lists.
 *
 * @param isOpen true once the reader asked for the whole list.
 * @return every chapter that passes the filters; without a filter only the first ten of a long book.
 */
fun cookbookRows(
    chapters: List<StoryPageChapterAnswer>,
    filters: CookbookFilters,
    isOpen: Boolean,
): List<StoryPageChapterAnswer> = when {
    filters.isOn -> chapters.filter { it.passes(filters) }
    isOpen -> chapters
    else -> chapters.take(FOLDED_ROWS)
}

/** An introduction and a recipe without the fact asked for never pass a filter. */
private fun StoryPageChapterAnswer.passes(filters: CookbookFilters): Boolean {
    val summary = layoutSummary ?: return false
    // A vegan recipe is vegetarian too.
    val isVegetarian = summary.diets.any { it == DietItem.VEGETARIAN || it == DietItem.VEGAN }
    val minutes = summary.totalMinutes
    val isQuick = minutes != null && minutes < QUICK_MINUTES
    return (!filters.isVegetarian || isVegetarian) && (!filters.isQuick || isQuick)
}
