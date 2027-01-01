/*
 * A writer at a recipe or a how-to, for the tests in this folder (S1-E16-44).
 * Who uses it: LayoutPageTest and LayoutPhotosTest; what would be saved is in [saved].
 */
package tech.ghemotoc.android.recipes

import tech.ghemotoc.core.rules.HowToDraft
import tech.ghemotoc.core.rules.HowToTextWords
import tech.ghemotoc.core.rules.LayoutDraft
import tech.ghemotoc.core.rules.RecipeDraft
import tech.ghemotoc.core.rules.RecipeTextWords
import tech.ghemotoc.data.ChapterWords
import tech.ghemotoc.data.HOW_TO_LAYOUT
import tech.ghemotoc.data.RECIPE_LAYOUT
import tech.ghemotoc.data.draftOf
import tech.ghemotoc.data.fieldsOf
import tech.ghemotoc.ui.recipes.LayoutPage
import tech.ghemotoc.ui.recipes.OpenRow

/** Keeps what the page would save. @param body the text the chapter has. */
class Cook(private val stored: LayoutDraft = RecipeDraft(), body: String = "") {
    var saved: ChapterWords? = null
    private val words = if (stored is RecipeDraft) recipeWords else howToWords
    val page = LayoutPage(ChapterWords("Bread", body, fieldsOf(stored)), stored, words) { saved = it }

    /** The recipe as the account would have it now. */
    val recipe: RecipeDraft get() = draftOf(RECIPE_LAYOUT, saved?.fields) as RecipeDraft

    /** The how-to as the account would have it now. */
    val howTo: HowToDraft get() = draftOf(HOW_TO_LAYOUT, saved?.fields) as HowToDraft

    /** The open row, to type in. */
    internal inline fun <reified Row : OpenRow> open(): Row = page.open as Row
}

private val recipeWords = RecipeTextWords(
    language = "en",
    serves = "Serves",
    prep = "Prep",
    cook = "Cook",
    rest = "Rest",
    ingredients = "Ingredients",
    steps = "Steps",
    tips = "Tips",
    storyBehind = "The story behind it",
    contains = "Contains",
    minutes = { "$it min" },
    unit = { it },
    tick = { it.name.lowercase() },
)

private val howToWords = HowToTextWords(
    language = "en",
    difficulty = "Difficulty",
    time = "Time",
    makes = "Makes",
    materials = "Materials",
    tools = "Tools",
    safetyNotes = "Safety notes",
    steps = "Steps",
    storyBehind = "The story behind it",
    level = { it.name.lowercase() },
    duration = { "$it min" },
    check = { "Check: $it" },
)
